# Gün 8 · Modül 1 — Konfigürasyon, secret ve sağlık kontrolü
## Lab: ConfigMap, Secret, probe ve hatalı probe'un canlı etkisi

**Süre:** 40 dk · **Ön koşul:** Gün 7 tamamlanmış, uygulama cluster'da çalışıyor

### Modülden hatırlayın

- **Konfigürasyon imajdan ayrılır.** Aynı imaj dev, test ve prod'da farklı ConfigMap ile çalışır. İmajı yeniden derlemek zorunda kalmazsınız.
- **Secret base64'tür, şifreleme değildir.** Erişim kontrolü RBAC ile, at-rest şifreleme etcd düzeyinde ayrıca yapılandırılır.
- **`envFrom` ile bağlanan değer pod yeniden başlamadan değişmez.** Dosya olarak mount edilen ConfigMap ise pod yeniden başlamadan güncellenir.
- **Üç probe üç ayrı soruya cevap verir:** `startupProbe` "açılış bitti mi", `readinessProbe` "trafik alsın mı", `livenessProbe` "yeniden başlatılsın mı".
- **Liveness bağımlılığa bakmamalıdır.** Veri tabanı düştüğünde uygulamayı yeniden başlatmak sorunu çözmez, çoğaltır.
- **`preStop` + `terminationGracePeriodSeconds`** kapanışta istek düşürmemeyi sağlar.

### Ne yapacaksınız

Ayarları manifestten çıkarıp ConfigMap ve Secret'a taşıyacak, üç probe'u
ekleyecek ve **yanlış ayarlanmış bir liveness probe'un uygulamayı nasıl
öldürdüğünü canlı göreceksiniz.** Sonra ConfigMap'i dosya olarak bağlayıp
env ile farkını kanıtlayacaksınız.

### Başlamadan önce

```bash
kubectl -n ctech get pods
kubectl -n ctech get deploy api -o jsonpath='{.spec.template.spec.containers[0].env[*].name}'; echo
```

Env değişkenlerinin manifest içine gömülü olduğunu görün. Bugün bunu düzelteceksiniz.

### Adımlar

#### 1. Ayarları ayırın

`k8s/05-api-config.yaml` yazın. İki nesne olacak:

**ConfigMap `api-ayar`** — sırrı olmayan her şey:

| Anahtar | Değer |
|---|---|
| `DB_HOST` | `postgres` |
| `DB_PORT` | `"5432"` |
| `DB_NAME`, `DB_USER` | `ctech` |
| `REDIS_URL` | `redis://redis:6379` |
| `REDIS_COMMAND_TIMEOUT_MS` | `"500"` |
| `CACHE_TTL_SECONDS` | `"30"` |
| `LOG_LEVEL` | `info` |
| `SLOW_START_SECONDS` | `"0"` |
| `ENABLE_DEBUG_ENDPOINTS` | `"false"` |

Sayısal değerler **tırnak içinde** olmalı; ConfigMap `data` alanı yalnızca
string kabul eder.

**Secret `api-gizli`** — `DB_PASSWORD` ve `PAYMENT_API_KEY`. `stringData:`
kullanın.

> `PAYMENT_API_KEY` şu an uygulama kodunda gömülü duruyor. Gün 9'da secret
> tarayıcı onu bulacak ve koddan silip buraya taşıyacaksınız. Yeri şimdiden hazır.

#### 2. Deployment'ı ConfigMap ve Secret'a bağlayın

`k8s/30-api.yaml` içindeki uzun `env:` listesini silin ve yerine:

```yaml
          envFrom:
            - configMapRef:
                name: api-ayar
            - secretRef:
                name: api-gizli
```

```bash
kubectl apply -f k8s/05-api-config.yaml -f k8s/30-api.yaml
kubectl -n ctech rollout status deploy/api
```

Secret'ın gerçekte ne olduğunu görün:

```bash
kubectl -n ctech get secret api-gizli -o jsonpath='{.data.DB_PASSWORD}'; echo
kubectl -n ctech get secret api-gizli -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo
```

**Base64 şifreleme değildir.** Secret'ı koruyan şey RBAC'tır: kimin
`get secret` yetkisi olduğudur. Modül 3'te bunu kuracaksınız.

#### 3. Üç probe'u ekleyin

`k8s/30-api.yaml` içinde container'a ekleyin:

```yaml
          # Acilis butcesi: 3 sn x 20 = 60 sn. Bu sure boyunca liveness ve
          # readiness beklemede kalir; yavas acilan uygulama oldurulmez.
          startupProbe:
            httpGet: {path: /ready, port: http}
            periodSeconds: 3
            failureThreshold: 20

          # Trafik alsin mi? Bagimliliklara BAKAR.
          readinessProbe:
            httpGet: {path: /ready, port: http}
            periodSeconds: 5
            timeoutSeconds: 2
            failureThreshold: 3

          # Yeniden baslatilsin mi? Sadece surece bakar, bagimliliga BAKMAZ.
          livenessProbe:
            httpGet: {path: /health, port: http}
            periodSeconds: 10
            timeoutSeconds: 2
            failureThreshold: 3
```

İki uç noktanın farkını görün:

```bash
kubectl -n ctech run test --rm -it --restart=Never --image=curlimages/curl -- \
  sh -c 'curl -s http://api:3000/health; echo; curl -s http://api:3000/ready'
```

`/health` yalnızca sürecin ayakta olduğunu söyler. `/ready` veri tabanı ve
cache durumunu da içerir. **Liveness'ı `/ready`'ye bağlarsanız**, veri tabanı
bir dakika düştüğünde bütün API pod'ları yeniden başlar ve olay büyür.

#### 4. Yavaş açılışı deneyin

ConfigMap'te `SLOW_START_SECONDS` değerini `"45"` yapın:

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"SLOW_START_SECONDS":"45"}}'
kubectl -n ctech rollout restart deploy/api
kubectl -n ctech get pods -l app=api -w
```

Pod `Running` ama `READY 0/1` durumunda kalıyor. `describe` edin:

```bash
kubectl -n ctech describe pod -l app=api | grep -A5 "Startup\|Readiness"
```

Startup probe 60 saniyelik bütçe verdiği için pod **öldürülmedi**, sadece
trafik almadı. Bütçe 45 saniyeden kısa olsaydı sonsuz yeniden başlatma
döngüsüne girerdi.

Geri alın:

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"SLOW_START_SECONDS":"0"}}'
kubectl -n ctech rollout restart deploy/api
kubectl -n ctech rollout status deploy/api
```

#### 5. Agresif liveness probe ile pod'ları öldürün

Bu adım labın en öğretici kısmıdır. Liveness'ı bilerek kötü ayarlayın:

```yaml
          livenessProbe:
            httpGet: {path: /ready, port: http}   # YANLIS: bagimliliga bakiyor
            periodSeconds: 2
            timeoutSeconds: 1
            failureThreshold: 1                   # YANLIS: tek hatada oldur
```

```bash
kubectl apply -f k8s/30-api.yaml
kubectl -n ctech rollout status deploy/api --timeout=120s
```

Şimdi veri tabanını düşürün:

```bash
kubectl -n ctech scale deploy postgres --replicas=0
kubectl -n ctech get pods -l app=api -w
```

`RESTARTS` sütununun arttığını göreceksiniz. Olayları okuyun:

```bash
kubectl -n ctech describe pod -l app=api | grep -A3 "Liveness"
```

**Ne oldu?** Veri tabanı geçici olarak yok. Uygulamanın kendisi sağlıklı ve
veri tabanı dönünce çalışacak. Ama liveness probe `/ready`'ye baktığı için
"uygulama bozuk" diye karar verdi ve container'ı öldürdü. Yeniden başlayan
container da aynı sebeple ölecek. **Geçici bir bağımlılık arızası, kalıcı
bir uygulama arızasına dönüştü.**

Veri tabanını geri getirin:

```bash
kubectl -n ctech scale deploy postgres --replicas=1
```

**Çalışma kâğıdına yazın:** Bu davranış üretimde saat 03:00'te olsa, nöbetçi
mühendis ekranda ne görürdü ve muhtemelen neyi suçlardı?

#### 6. Doğru ayara dönün

Adım 3'teki liveness tanımına geri dönün: `/health`, `periodSeconds: 10`,
`failureThreshold: 3`.

```bash
kubectl apply -f k8s/30-api.yaml
kubectl -n ctech rollout status deploy/api
```

Aynı testi tekrarlayın — postgres'i düşürün. Bu sefer pod'lar
`READY 0/1` olur ama **yeniden başlamaz**. Doğru davranış budur: trafik
almazlar, ama ölmezler.

```bash
kubectl -n ctech scale deploy postgres --replicas=0
kubectl -n ctech get pods -l app=api
kubectl -n ctech scale deploy postgres --replicas=1
```

#### 7. ConfigMap'i dosya olarak bağlayın

Env değişkeni ile dosya mount'u arasındaki farkı kanıtlayacaksınız.

`k8s/05-api-config.yaml` içine ikinci bir ConfigMap ekleyin:

```yaml
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: ozellik-bayraklari
  namespace: ctech
data:
  ozellikler.json: |
    {
      "yeni_sepet": false,
      "kampanya_banneri": true
    }
```

`k8s/30-api.yaml` içinde container'a `volumeMounts`, pod spec'ine `volumes` ekleyin:

```yaml
          volumeMounts:
            - name: bayraklar
              mountPath: /etc/ctech/ozellikler
              readOnly: true
      volumes:
        - name: bayraklar
          configMap:
            name: ozellik-bayraklari
```

> `readOnlyRootFilesystem: true` ayarınız varsa bu mount yine çalışır;
> ConfigMap volume'ları zaten salt okunurdur.

```bash
kubectl apply -f k8s/05-api-config.yaml -f k8s/30-api.yaml
kubectl -n ctech rollout status deploy/api
POD=$(kubectl -n ctech get pod -l app=api -o jsonpath='{.items[0].metadata.name}')
kubectl -n ctech exec $POD -- cat /etc/ctech/ozellikler/ozellikler.json
```

Şimdi ConfigMap'i değiştirin ve **pod'u yeniden başlatmadan** bekleyin:

```bash
kubectl -n ctech patch configmap ozellik-bayraklari --type=merge \
  -p '{"data":{"ozellikler.json":"{\n  \"yeni_sepet\": true,\n  \"kampanya_banneri\": true\n}\n"}}'

# kubelet senkronu ~60 saniye surer
kubectl -n ctech exec $POD -- cat /etc/ctech/ozellikler/ozellikler.json
kubectl -n ctech get pod $POD -o jsonpath='restart sayisi: {.status.containerStatuses[0].restartCount}'; echo
```

Dosya güncellendi, restart sayısı **0**.

Aynı şeyi env ile deneyin:

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"LOG_LEVEL":"debug"}}'
kubectl -n ctech exec $POD -- printenv LOG_LEVEL
```

Hâlâ `info`. Env değişkeni pod başlangıcında bir kez okunur.

| | `envFrom` / `env` | Dosya olarak mount |
|---|---|---|
| Değişiklik pod'a yansır mı | Hayır, restart gerekir | Evet, ~60 sn içinde |
| Uygulama nasıl okur | `process.env.X` | Dosyayı okur, gerekirse izler |
| Ne için uygun | Bağlantı bilgisi, sabit ayar | Özellik bayrağı, sık değişen politika |

Geri alın:

```bash
kubectl -n ctech patch configmap api-ayar --type=merge -p '{"data":{"LOG_LEVEL":"info"}}'
```

#### 8. Kapanışta istek düşürmeyin

Pod silindiğinde iki şey **aynı anda** olur: kubelet SIGTERM gönderir ve
endpoint controller pod'u Service'ten çıkarır. Sıra garanti değildir; SIGTERM
önce gelirse uygulama kapanırken hâlâ trafik alıyor olabilir.

`k8s/30-api.yaml` pod spec'ine ekleyin:

```yaml
      terminationGracePeriodSeconds: 30
```

ve container'a:

```yaml
          lifecycle:
            preStop:
              exec:
                command:
                  - sh
                  - -c
                  - "sleep 5"
```

`preStop` SIGTERM'den **önce** çalışır. Bu 5 saniye, endpoint listelerinin
güncellenmesi için yeterli süreyi verir. Uygulama o sırada hâlâ ayakta ve
gelen istekleri yanıtlıyor.

```bash
kubectl apply -f k8s/30-api.yaml
kubectl -n ctech rollout status deploy/api
POD=$(kubectl -n ctech get pod -l app=api -o jsonpath='{.items[0].metadata.name}')
time kubectl -n ctech delete pod $POD
```

Silme yaklaşık 5-8 saniye sürer: 5 saniye `preStop`, sonra SIGTERM ve
uygulamanın kendi düzgün kapanışı.

Uygulama koduna Gün 1'de eklediğiniz SIGTERM işleyicisi olmasaydı bu 30
saniye sürer ve pod `SIGKILL` ile ölürdü.

#### 9. Commit edin

```bash
cd ~/ctech-store
git add k8s/
git commit -m "feat(k8s): configmap, secret, probe ve duzgun kapanis"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-08/dogrula.sh 1
```

Şunlara cevap verebilmelisiniz:

1. Liveness probe'u `/ready`'ye bağlarsanız veri tabanı düştüğünde ne olur?
2. Startup probe olmasaydı yavaş açılan uygulamada ne yaşanırdı?
3. ConfigMap'i env olarak bağladınız ve değiştirdiniz. Pod'da ne değişti?
4. Secret base64 ise onu koruyan şey nedir?
5. `preStop` olmasaydı hangi tür hata kullanıcıya yansırdı?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `CreateContainerConfigError` | ConfigMap ya da Secret adı yanlış; `describe pod` söyler |
| Pod `Running` ama `READY 0/1` sürekli | Readiness geçmiyor; `/ready` çıktısını `exec` ile okuyun |
| `RESTARTS` sürekli artıyor | Liveness çok agresif ya da yanlış uç noktaya bakıyor |
| ConfigMap değişti, dosya değişmedi | `subPath` ile mount ettiniz — `subPath` canlı güncellenmez |
| `Error: failed to create containerd task ... read-only` | Yazılabilir dizin gerekiyorsa `emptyDir` mount edin |

### Bitirdiyseniz

Bir sonraki labda kaynak sınırları, kalıcı depolama ve otomatik ölçekleme
ekleyeceksiniz.

Erken bitirdiyseniz: `SLOW_START_SECONDS` değerini `"90"` yapıp startup
probe bütçesinin (60 sn) yetmediği durumu gözleyin. `CrashLoopBackOff`
başladığında `describe` çıktısındaki mesajı okuyun ve düzeltin.
