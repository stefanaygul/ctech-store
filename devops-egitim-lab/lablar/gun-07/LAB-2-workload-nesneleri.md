# Gün 7 · Modül 2 — Temel workload nesneleri
## Lab: Deployment, çoklu replica ve self-healing

**Süre:** 40 dk · **Ön koşul:** Modül 1 labı (çalışan cluster)

### Modülden hatırlayın

- **Pod** en küçük birimdir ve birden fazla container barındırabilir; aynı ağ ad alanını ve volume'ları paylaşırlar.
- **Init container** ana container'lardan **önce** ve **sırayla** çalışır, bitmek zorundadır. Bağımlılık beklemek ve migration çalıştırmak için.
- **Sidecar** ana container ile **birlikte** çalışır. Log toplama, proxy, sertifika yenileme için.
- **Deployment** durumsuz uygulamalar içindir ve ReplicaSet üzerinden pod yönetir.
- **StatefulSet** sabit ad ve kalıcı diske ihtiyacı olan uygulamalar için; **DaemonSet** her düğümde bir kopya için; **Job/CronJob** biten işler için.

### Ne yapacaksınız

Uygulamanızı cluster'da çalıştıracaksınız. Manifestleri **siz** yazacaksınız.
Sonra bir init container ekleyecek, self-healing'i canlı göreceksiniz ve
diğer workload türlerinin ne zaman gerektiğini bir tabloya dolduracaksınız.

### Başlamadan önce

```bash
kubectl get nodes && kubectl version --short 2>/dev/null | head -2
```

### Adımlar

#### 1. Manifest dizinini oluşturun

```bash
cd ~/ctech-store
mkdir -p k8s
cd k8s
```

Dosya adlarına sayı öneki koyun; `kubectl apply -f k8s/` alfabetik uygular
ve bağımlılık sırası böyle korunur:

```
00-namespace.yaml
10-postgres.yaml
20-redis.yaml
30-api.yaml
40-web.yaml
```

#### 2. Namespace oluşturun

`00-namespace.yaml` yazın: adı `ctech`, bir de `app.kubernetes.io/part-of: ctech-store`
label'ı olsun.

```bash
kubectl apply -f 00-namespace.yaml
kubectl get ns ctech
```

Namespace neden? Aynı cluster'da başka takımlar da çalışacak. İsim çakışması,
kota ve yetki sınırı namespace düzeyinde kurulur.

#### 3. Veri tabanını ve cache'i yazın

`10-postgres.yaml` içinde üç nesne olacak:

| Nesne | Ne için |
|---|---|
| `Secret` (`postgres-kimlik`) | `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` |
| `Deployment` (`postgres`) | `postgres:16-alpine`, env'leri Secret'tan `secretKeyRef` ile alır |
| `Service` (`postgres`) | ClusterIP, port 5432 |

`20-redis.yaml` içinde `redis:7-alpine` Deployment'ı ve `redis` Service'i.

> Bugün veri tabanı Deployment ile çalışıyor ve pod silinince veri gidiyor.
> Bu **yanlış** ama bilerek. Yarın (Gün 8 Modül 2) PVC ile düzelteceğiz;
> önce kaybı yaşamak gerekiyor.

Secret'ı yazarken `stringData:` kullanın, `data:` base64 ister:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: postgres-kimlik
  namespace: ctech
type: Opaque
stringData:
  POSTGRES_USER: ctech
  POSTGRES_PASSWORD: ctech
  POSTGRES_DB: ctech
```

> Bu Secret base64'tür, şifreleme değildir. Gün 8'de neden yeterli
> olmadığını ve alternatiflerini konuşacağız.

#### 4. API dağıtımını kendiniz yazın

`30-api.yaml`. Gerekenler:

| Alan | Değer |
|---|---|
| `kind` | `Deployment` |
| `metadata.name` | `api` |
| `spec.replicas` | 2 |
| `spec.selector.matchLabels` | `app: api` |
| `spec.template.metadata.labels` | `app: api` — **selector ile aynı olmalı** |
| Container imajı | `registry.egitim.local:5050/egitim/$USER-ctech-store/api:v1` |
| Port | `containerPort: 3000`, `name: http` |
| Env | `DB_HOST=postgres`, `DB_PORT=5432`, `DB_NAME=ctech`, `DB_USER=ctech`, `DB_PASSWORD=ctech`, `REDIS_URL=redis://redis:6379`, `LOG_LEVEL=info` |

Aynı dosyaya `api` adında bir `Service` ekleyin: `port: 3000`,
`targetPort: http`, selector `app: api`.

**`targetPort: http` neden isimle?** Container portunu 3000'den 8080'e
taşırsanız Service'e dokunmanız gerekmez. İsimle bağlamak kırılganlığı azaltır.

**En sık hata:** `spec.selector.matchLabels` ile `spec.template.metadata.labels`
farklı yazılır. O zaman Deployment kendi ürettiği pod'ları tanımaz ve sonsuz
pod üretir. Yazdıktan sonra iki bloğu yan yana kontrol edin.

#### 5. Web dağıtımını yazın

`40-web.yaml`: `web` Deployment (1 replica, `web:v1` imajı, port 8080) ve
`web` Service (port 8080).

#### 6. Hepsini uygulayın

```bash
cd ~/ctech-store
kubectl apply -f k8s/
```

`created` satırlarını sayın; her manifestteki her nesne için bir satır olmalı.

#### 7. Ayağa kalkmasını izleyin

```bash
kubectl -n ctech get pods -w
```

`Ctrl+C` ile çıkın. Beş pod `Running` olmalı.

Takılan varsa sırayla:

```bash
kubectl -n ctech get pods
kubectl -n ctech describe pod <pod-adi>     # Events bolumu en alttadir
kubectl -n ctech logs <pod-adi>
```

#### 8. Bir init container ekleyin

API pod'ları veri tabanı hazır olmadan başlarsa hata verip yeniden başlıyor.
`CrashLoopBackOff` görmüş olabilirsiniz. Düzeltin.

`30-api.yaml` içinde `spec.template.spec` altına, `containers`'ın **yanına**
(içine değil) ekleyin:

```yaml
      initContainers:
        - name: veritabani-bekle
          image: postgres:16-alpine
          command:
            - sh
            - -c
            - |
              until pg_isready -h postgres -p 5432 -U ctech; do
                echo "postgres bekleniyor..."
                sleep 2
              done
              echo "postgres hazir"
```

Uygulayın ve izleyin:

```bash
kubectl apply -f k8s/30-api.yaml
kubectl -n ctech get pods -l app=api -w
```

`Init:0/1` durumunu göreceksiniz — init container çalışıyor, ana container
henüz başlamadı. Logunu okuyun:

```bash
kubectl -n ctech logs -l app=api -c veritabani-bekle --tail=5
```

**Çalışma kâğıdına yazın:** Bu bekleme işini init container yerine
uygulamanın kendi içine koysaydınız ne kazanır, ne kaybederdiniz?

#### 9. Self-healing'i görün

```bash
kubectl -n ctech get pods -l app=api
kubectl -n ctech delete pod -l app=api
kubectl -n ctech get pods -l app=api
```

İki pod silindi, iki yeni pod geldi. Ama **hizmet kesildi mi?**

İkinci bir terminalde sürekli istek atarken tekrar deneyin:

```bash
# terminal 1
kubectl -n ctech run yuk --rm -it --restart=Never --image=curlimages/curl -- \
  sh -c 'while true; do curl -s -o /dev/null -w "%{http_code} " http://api:3000/health; sleep 0.3; done'

# terminal 2
kubectl -n ctech delete pod -l app=api
```

Bir süre `000` ya da boşluk göreceksiniz — kesinti oldu. İki replica olması
tek başına yetmedi çünkü ikisini de aynı anda sildiniz.

Şimdi kademeli deneyin:

```bash
kubectl -n ctech rollout restart deployment/api
```

Bu sefer kesinti çok daha kısa; Deployment pod'ları teker teker değiştirdi.
Gün 9'da bunu `maxUnavailable` ile tam olarak kontrol edeceksiniz.

#### 10. Diğer workload türlerini yerine oturtun

Bir Job çalıştırın — veri tabanındaki ürün sayısını saysın:

```bash
kubectl -n ctech create job urun-say --image=postgres:16-alpine -- \
  sh -c 'PGPASSWORD=ctech psql -h postgres -U ctech -d ctech -tAc "select count(*) from products"'
kubectl -n ctech wait --for=condition=complete job/urun-say --timeout=60s
kubectl -n ctech logs job/urun-say
```

Job biten bir iştir; `Completed` durumunda kalır ve yeniden başlatılmaz.

Tabloyu **siz** doldurun (`k8s/WORKLOAD-NOTU.md` dosyasına yazın):

| Nesne | Ne zaman kullanılır | Ctech Store'da hangi bileşen |
|---|---|---|
| Deployment | | |
| StatefulSet | | |
| DaemonSet | | |
| Job | | |
| CronJob | | |

İpuçları: hangisi sabit pod adına ihtiyaç duyar? Hangisi her düğümde bir
kopya ister? Hangisi bitince durur? Gün 10'da log toplayıcı kuracaksınız —
o hangisi olmalı?

#### 11. Cluster içinden test edin

```bash
kubectl -n ctech run test --rm -it --restart=Never --image=curlimages/curl -- \
  sh -c 'curl -s http://api:3000/health; echo; curl -s "http://api:3000/api/products?limit=2"'
```

`api` adı nasıl çözümlendi? CoreDNS. Servis adının tam hali:

```
api.ctech.svc.cluster.local
```

Aynı namespace içinden kısa ad yeter. Başka namespace'ten `api.ctech` gerekir.

#### 12. Commit edin

```bash
cd ~/ctech-store
git add k8s/
git commit -m "feat(k8s): ctech store manifestleri, init container ile"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-07/dogrula.sh 2
```

Şunlara cevap verebilmelisiniz:

1. `selector.matchLabels` ile `template.metadata.labels` farklı olsaydı ne olurdu?
2. Init container ile sidecar arasındaki fark nedir? Hangisi biter?
3. İki replica olduğu halde neden kesinti yaşadınız?
4. Log toplayıcı hangi workload türü olmalı ve neden?
5. `kubectl delete pod` ile `kubectl rollout restart` arasındaki fark nedir?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `CrashLoopBackOff` | `kubectl logs <pod> --previous` — çoğu zaman DB bağlantısı |
| `ImagePullBackOff` | İmaj adı yanlış ya da registry erişilemiyor |
| `Init:0/1` takılı kaldı | Init container'ın beklediği servis hiç gelmiyor; `logs -c <init-adi>` |
| Pod sayısı sürekli artıyor | Selector ile template label'ları uyuşmuyor |
| `Pending` | Düğümde kaynak yok ya da scheduler uygun düğüm bulamıyor; `describe` edin |
| `Service` var ama bağlanılamıyor | `kubectl -n ctech get endpoints api` — boşsa selector eşleşmiyor |

### Bitirdiyseniz

Bir sonraki labda bu uygulamayı cluster dışına açacaksınız.

Erken bitirdiyseniz: API Deployment'ına bir sidecar ekleyin — `busybox`
tabanlı, her 5 saniyede pod adını yazan bir container. İki container'ın
aynı pod'da olduğunu `kubectl -n ctech get pods` çıktısındaki `READY 2/2`
sütunundan doğrulayın.
