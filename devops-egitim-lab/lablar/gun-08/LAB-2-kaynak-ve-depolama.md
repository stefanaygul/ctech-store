# Gün 8 · Modül 2 — Kaynak yönetimi ve storage
## Lab: Kalıcı depolama, veri kalıcılığı ve yük altında otomatik ölçekleme

**Süre:** 45 dk · **Ön koşul:** Modül 1 labı

### Modülden hatırlayın

- **`requests` scheduler içindir**, `limits` kubelet ve çekirdek içindir. Scheduler yalnızca `requests`'e bakarak düğüm seçer.
- **QoS sınıfı `requests` ve `limits` ilişkisinden çıkar:** eşitse `Guaranteed`, farklıysa `Burstable`, hiçbiri yoksa `BestEffort`. Kaynak baskısında önce `BestEffort` öldürülür.
- **CPU sıkıştırılabilir, bellek değildir.** CPU limitini aşan yavaşlar; bellek limitini aşan `OOMKilled` olur.
- **LimitRange** varsayılan verir, **ResourceQuota** namespace toplamını sınırlar.
- **Pod'un diski geçicidir.** Kalıcı veri `PersistentVolumeClaim` ister.
- **HPA metrics-server'a bağlıdır** ve `requests` üzerinden yüzde hesaplar. `requests` yoksa HPA çalışamaz.

### Ne yapacaksınız

Kaynak sınırlarını ekleyip QoS sınıflarını göreceksiniz. Belleği bilerek
aşıp `OOMKilled` üreteceksiniz. Veri tabanına kalıcı disk bağlayıp veri
kaybını önleyecek, sonra yük üretip HPA'nın ölçeklendiğini izleyeceksiniz.

### Başlamadan önce

```bash
kubectl top nodes
```

Çıktı geliyorsa metrics-server çalışıyor. `Metrics API not available`
diyorsa HPA adımı çalışmaz; eğitmene haber verin.

### Adımlar

#### 1. Kaynak isteklerini ve limitlerini ekleyin

`k8s/30-api.yaml` container'ına ekleyin:

```yaml
          resources:
            requests:
              cpu: 50m
              memory: 96Mi
            limits:
              cpu: 500m
              memory: 256Mi
```

Aynısını `web`, `postgres` ve `redis` için de yapın (değerleri kendiniz
seçin, `postgres` için bellek daha yüksek olmalı).

```bash
kubectl apply -f k8s/
kubectl -n ctech get pods -o custom-columns='POD:.metadata.name,QOS:.status.qosClass'
```

#### 2. QoS sınıflarını üretin ve görün

Üç geçici pod oluşturup farkı görün:

```bash
kubectl -n ctech run qos-guaranteed --image=registry.k8s.io/pause:3.9 --restart=Never \
  --overrides='{"spec":{"containers":[{"name":"c","image":"registry.k8s.io/pause:3.9","resources":{"requests":{"cpu":"100m","memory":"64Mi"},"limits":{"cpu":"100m","memory":"64Mi"}}}]}}'

kubectl -n ctech run qos-burstable --image=registry.k8s.io/pause:3.9 --restart=Never \
  --overrides='{"spec":{"containers":[{"name":"c","image":"registry.k8s.io/pause:3.9","resources":{"requests":{"cpu":"50m","memory":"32Mi"},"limits":{"cpu":"200m","memory":"128Mi"}}}]}}'

kubectl -n ctech run qos-besteffort --image=registry.k8s.io/pause:3.9 --restart=Never

kubectl -n ctech get pods -o custom-columns='POD:.metadata.name,QOS:.status.qosClass' | grep qos
```

Beklenen:

```
qos-besteffort   BestEffort
qos-burstable    Burstable
qos-guaranteed   Guaranteed
```

| QoS | Koşul | Kaynak baskısında |
|---|---|---|
| `Guaranteed` | Her container'da `requests == limits` (cpu ve memory) | En son öldürülür |
| `Burstable` | En az bir `requests` var, `limits` ile eşit değil | Ortada |
| `BestEffort` | Hiç `requests`/`limits` yok | **İlk öldürülür** |

**Çalışma kâğıdına yazın:** API'niz hangi sınıfta? Veri tabanınız hangi
sınıfta olmalı ve neden?

```bash
kubectl -n ctech delete pod qos-guaranteed qos-burstable qos-besteffort
```

#### 3. Bellek limitini aşıp OOMKilled üretin

Debug uç noktalarını açın:

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"ENABLE_DEBUG_ENDPOINTS":"true"}}'
kubectl -n ctech rollout restart deploy/api && kubectl -n ctech rollout status deploy/api
```

Bellek sızdırın:

```bash
kubectl -n ctech run sizinti --rm -it --restart=Never --image=curlimages/curl -- \
  sh -c 'for i in $(seq 1 40); do curl -s -X POST "http://api:3000/api/debug/leak?mb=20" >/dev/null; done'
kubectl -n ctech get pods -l app=api
kubectl -n ctech describe pod -l app=api | grep -A6 "Last State"
```

Beklenen:

```
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
```

**Exit code 137** = 128 + 9 (SIGKILL). Çekirdek container'ı öldürdü, uygulama
kendini kapatma şansı bulamadı. CPU limitinde bu olmaz — CPU'yu aşan süreç
yalnızca yavaşlar.

Temizleyin:

```bash
kubectl -n ctech rollout restart deploy/api
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"ENABLE_DEBUG_ENDPOINTS":"false"}}'
```

#### 4. LimitRange ve ResourceQuota ekleyin

Kaynak yazmayı unutan bir geliştirici `BestEffort` pod üretir ve o pod ilk
öldürülür. Namespace düzeyinde varsayılan koyun.

`k8s/25-limitrange.yaml` yazın: bir `LimitRange` (`default`, `defaultRequest`,
`max`) ve bir `ResourceQuota` (`requests.cpu`, `requests.memory`,
`limits.cpu`, `limits.memory`, `pods`).

> `limits.cpu` kotasını HPA'nızın en büyük halini karşılayacak kadar verin:
> `maxReplicas × limits.cpu` + diğer bileşenler. Dar bir kota HPA'yı sessizce
> durdurur; sebebi yalnızca `describe hpa` çıktısındaki olaylarda görünür.

```bash
kubectl apply -f k8s/25-limitrange.yaml
```

Kaynak tanımı olmayan bir pod artık ne alıyor?

```bash
kubectl -n ctech run limitsiz --image=registry.k8s.io/pause:3.9 --restart=Never
kubectl -n ctech get pod limitsiz -o jsonpath='{.spec.containers[0].resources}'; echo
kubectl -n ctech get pod limitsiz -o jsonpath='{.status.qosClass}'; echo
kubectl -n ctech delete pod limitsiz
```

`BestEffort` değil `Burstable` — LimitRange devreye girdi.

`max` sınırını aşmayı deneyin:

```bash
kubectl -n ctech run cokbuyuk --image=registry.k8s.io/pause:3.9 --restart=Never \
  --overrides='{"spec":{"containers":[{"name":"c","image":"registry.k8s.io/pause:3.9","resources":{"limits":{"memory":"2Gi"}}}]}}'
```

Beklenen:

```
Error from server (Forbidden): ... maximum memory usage per Container is 512Mi, but limit is 2Gi
```

Kota kullanımını görün:

```bash
kubectl -n ctech get resourcequota ctech-kota
```

#### 5. Pod'un nerede çalışacağını etkileyin

Düğüm etiketlerini görün:

```bash
kubectl get nodes --show-labels | tr ',' '\n' | grep -E 'kubernetes.io/(os|arch|hostname)'
```

`nodeSelector` en basit yöntemdir. `k8s/30-api.yaml` pod spec'ine geçici olarak ekleyin:

```yaml
      nodeSelector:
        kubernetes.io/os: linux
```

Daha esnek olanı `affinity`'dir — "tercihen" diyebilirsiniz:

```yaml
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
            - weight: 100
              podAffinityTerm:
                labelSelector:
                  matchLabels:
                    app: api
                topologyKey: kubernetes.io/hostname
```

Bu, API replica'larını **farklı düğümlere** dağıtmayı tercih eder.
`preferred` olduğu için tek düğümlü cluster'da da çalışır; `required`
olsaydı ikinci replica `Pending` kalırdı.

```bash
kubectl apply -f k8s/30-api.yaml
kubectl -n ctech get pods -l app=api -o wide
```

| Mekanizma | Kim karar verir | Ne der |
|---|---|---|
| `nodeSelector` | Pod | "Şu etikete sahip düğümde çalış" |
| `affinity` / `antiAffinity` | Pod | "Tercihen şurada / şununla birlikte olma" |
| `taint` | **Düğüm** | "Bana özel izin olmadan pod gelmesin" |
| `toleration` | Pod | "O düğümün taint'ine dayanabilirim" |

Taint düğümden gelir, diğerleri pod'dan. GPU düğümleri, ayrılmış düğümler ve
control plane bu şekilde korunur:

```bash
kubectl describe node $(kubectl get nodes -o jsonpath='{.items[0].metadata.name}') | grep -A2 Taints
```

#### 6. Kalıcı depolama ekleyin

Şu an veri tabanı pod'u silinirse veri gider. Kanıtlayın:

```bash
kubectl -n ctech run say --rm -i --restart=Never --image=postgres:16-alpine -- \
  sh -c 'PGPASSWORD=ctech psql -h postgres -U ctech -d ctech -tAc "select count(*) from products"'
kubectl -n ctech delete pod -l app=postgres
kubectl -n ctech wait --for=condition=ready pod -l app=postgres --timeout=120s
kubectl -n ctech run say --rm -i --restart=Never --image=postgres:16-alpine -- \
  sh -c 'PGPASSWORD=ctech psql -h postgres -U ctech -d ctech -tAc "select count(*) from products"'
```

`k8s/15-postgres-pvc.yaml` yazın:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: postgres-veri
  namespace: ctech
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 2Gi
```

`k8s/10-postgres.yaml` içinde `emptyDir` volume'unu PVC ile değiştirin:

```yaml
      volumes:
        - name: veri
          persistentVolumeClaim:
            claimName: postgres-veri
```

```bash
kubectl apply -f k8s/15-postgres-pvc.yaml -f k8s/10-postgres.yaml
kubectl -n ctech get pvc
```

`STATUS` `Bound` olmalı. `Pending` kalıyorsa StorageClass yok demektir:

```bash
kubectl get storageclass
```

#### 7. Kalıcılığı kanıtlayın

```bash
kubectl -n ctech wait --for=condition=ready pod -l app=postgres --timeout=180s
kubectl -n ctech run yaz --rm -i --restart=Never --image=postgres:16-alpine -- \
  sh -c "PGPASSWORD=ctech psql -h postgres -U ctech -d ctech -c \"insert into products (name, price, stock) values ('Kalicilik Testi', 1, 1)\""
kubectl -n ctech delete pod -l app=postgres
kubectl -n ctech wait --for=condition=ready pod -l app=postgres --timeout=180s
kubectl -n ctech run oku --rm -i --restart=Never --image=postgres:16-alpine -- \
  sh -c "PGPASSWORD=ctech psql -h postgres -U ctech -d ctech -tAc \"select name from products where name='Kalicilik Testi'\""
```

Kayıt duruyor.

> **Not:** Veri tabanı hâlâ Deployment ile çalışıyor. Gerçek üretimde
> StatefulSet kullanılır: sabit pod adı, sabit ağ kimliği ve her replica'ya
> ait ayrı PVC verir. Deployment iki replica'ya çıkarsa ikisi de **aynı**
> PVC'yi almaya çalışır ve `ReadWriteOnce` bunu engeller.

#### 8. Yatay ölçeklendirmeyi tanımlayın

`k8s/60-hpa.yaml` yazın:

| Alan | Değer |
|---|---|
| `apiVersion` | `autoscaling/v2` |
| `scaleTargetRef` | `Deployment/api` |
| `minReplicas` / `maxReplicas` | 2 / 6 |
| Metrik | CPU `Utilization`, `averageUtilization: 60` |
| `behavior.scaleUp.stabilizationWindowSeconds` | 15 |
| `behavior.scaleDown.stabilizationWindowSeconds` | 120 |

Yukarı hızlı, aşağı yavaş. Yük dalgalıysa sürekli ölçeklenip durmak
(**flapping**) kendi başına bir sorundur.

```bash
kubectl apply -f k8s/60-hpa.yaml
kubectl -n ctech get hpa
```

`TARGETS` sütununda `<unknown>` görüyorsanız bir dakika bekleyin;
metrics-server ilk örneklemeyi yapıyor. Kalıcıysa `requests` tanımı eksiktir.

#### 9. Yük üretip ölçeklenmeyi izleyin

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"ENABLE_DEBUG_ENDPOINTS":"true"}}'
kubectl -n ctech rollout restart deploy/api && kubectl -n ctech rollout status deploy/api

ISTEMCI=6 ~/ctech-store/araclar/yuk-uret.sh
```

Ayrı bir terminalde izleyin:

```bash
watch -n 5 'kubectl -n ctech get hpa api; kubectl -n ctech get pods -l app=api'
```

Beklenen ilerleme:

```
api   Deployment/api   cpu: 13%/60%    2  6  2
api   Deployment/api   cpu: 953%/60%   2  6  6
```

Yükü durdurun ve aşağı ölçeklenmeyi bekleyin:

```bash
~/ctech-store/araclar/yuk-uret.sh --durdur
```

`scaleDown` penceresi 120 saniye olduğu için hemen düşmez.

**Çalışma kâğıdına yazın:** `scaleDown.stabilizationWindowSeconds` değerini
15 yapsaydınız dalgalı yükte ne olurdu?

#### 10. Hata ayıklama uç noktalarını kapatın

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"ENABLE_DEBUG_ENDPOINTS":"false"}}'
kubectl -n ctech rollout restart deploy/api
```

`/api/debug/*` uç noktaları üretimde asla açık kalmamalıdır. Gün 9'da
güvenlik taraması bunu kontrol edecek.

#### 11. Commit edin

```bash
cd ~/ctech-store
git add k8s/
git commit -m "feat(k8s): kaynak sinirlari, limitrange, kalici depolama ve hpa"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-08/dogrula.sh 2
```

Şunlara cevap verebilmelisiniz:

1. Scheduler `requests`'e mi `limits`'e mi bakar? Neden?
2. CPU limitini aşan bir pod ne olur, bellek limitini aşan ne olur?
3. `BestEffort` bir pod'un riski nedir?
4. LimitRange ile ResourceQuota arasındaki fark nedir?
5. Veri tabanını iki replica'ya çıkarsanız PVC ile ne olur?
6. `requests` tanımlamadan HPA yazsaydınız ne olurdu?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| PVC `Pending` | StorageClass yok ya da `WaitForFirstConsumer` ve pod henüz yok |
| HPA `TARGETS <unknown>` | metrics-server yok ya da `requests` tanımlı değil |
| HPA ölçeklenmiyor | Yük gerçekten API'ye ulaşmıyor; NetworkPolicy engelliyor olabilir |
| Pod `Pending`, `Insufficient cpu` | `requests` düğüm kapasitesinden büyük |
| `exceeded quota` | ResourceQuota sınırı; `kubectl -n ctech get resourcequota` |
| Postgres pod'u `Pending` | Eski `emptyDir` pod'u PVC'yi bırakmadı; `kubectl -n ctech get pods` |

### Bitirdiyseniz

Bir sonraki labda yetkilendirme ve ağ izolasyonu ekleyeceksiniz.

Erken bitirdiyseniz: `postgres` Deployment'ını StatefulSet'e çevirin.
`volumeClaimTemplates` kullanın ve pod adının `postgres-0` olduğunu gözleyin.
Headless Service gerektiğini fark edeceksiniz — Gün 7 Modül 3'te yazmıştınız.
