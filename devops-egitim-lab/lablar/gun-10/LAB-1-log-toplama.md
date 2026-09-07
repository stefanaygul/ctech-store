# Gün 10 · Modül 1 — Observability ve logging
## Lab: Log toplama ve sorgulama altyapısı

**Süre:** 40 dk · **Ön koşul:** Gün 9 tamamlanmış

### Modülden hatırlayın

- **Observability üç ayak üzerinde durur:** log (ne oldu), metrik (ne kadar, ne sıklıkta), trace (istek hangi bileşenlerden geçti ve nerede zaman kaybetti).
- **Monitoring bildiğiniz soruları sorar, observability bilmediklerinizi.** "CPU %90'ın üstünde mi" monitoring; "bu tek yavaş isteğe ne oldu" observability.
- **Loki log içeriğini indekslemez**, yalnızca label'ları indeksler. Bu yüzden ucuzdur ve bu yüzden label seçimi kritiktir.
- **Yüksek kardinaliteli değer label olmaz.** `correlation_id` label yapılırsa her istek yeni bir stream açar ve Loki çöker.
- **Log toplamak yetmez, saklamak da bir karardır.** Retention ve maliyet baştan konuşulur.

### Ne yapacaksınız

Merkezi log altyapısını kuracak, log'ların gerçekten aktığını doğrulayacak
ve LogQL ile sorgulayacaksınız. Kardinalite tuzağını canlı göreceksiniz.

### Başlamadan önce

```bash
kubectl -n ctech get pods
kubectl -n ctech logs -l app=api --tail=3
```

Bir pod'un logunu görmek kolay. Şimdi bu soruyu sorun: **altı pod'dan
hangisinin logunda `error` var?** Tek tek bakmadan cevaplayamazsınız.
Bugün bunu çözüyorsunuz.

### Adımlar

#### 1. Neden merkezi log

Şu üç soruyu bugünkü araçlarınızla cevaplamayı deneyin:

```bash
kubectl -n ctech logs -l app=api --tail=20 | grep -i error
kubectl -n ctech get pods
```

| Soru | `kubectl logs` ile |
|---|---|
| Son bir saatte kaç hata oldu? | Sayamazsınız |
| Dün gece 03:00'te ne oldu? | Pod silinmişse log da gitti |
| Bu correlation ID hangi bileşenlerden geçti? | Her pod'da ayrı ayrı ararsınız |

Üçünün de cevabı merkezi log toplamadır.

**Log platformu seçimi** ayrı bir karardır:

| Platform | Yaklaşım | Ne zaman |
|---|---|---|
| **Loki** | Yalnızca label indeksi; içerik sıkıştırılıp saklanır | Kubernetes yerlisi, düşük maliyet, Grafana ile bütünleşik |
| **Elasticsearch / OpenSearch** | Tam metin indeksi | Karmaşık arama ve analiz gerekiyorsa; donanım maliyeti yüksek |
| **Bulut sağlayıcı** (CloudWatch, Stackdriver) | Yönetilen | Zaten o bulutta iseniz; taşınabilirlik düşük |

Bu labda Loki kullanıyoruz çünkü kaynak tüketimi eğitim ortamına uygun ve
"neden indekslemiyoruz" sorusu iyi bir tartışma açıyor.

#### 2. İzleme namespace'ini oluşturun

```bash
cd ~/ctech-store
mkdir -p loglama izleme
```

`izleme/00-namespace.yaml` yazın: `izleme` adında bir namespace.

#### 3. Loki'yi kurun

`loglama/40-loki.yaml` yazın. Gerekenler:

| Nesne | İçerik |
|---|---|
| `ConfigMap` | Loki yapılandırması: `auth_enabled: false`, filesystem storage, retention |
| `Deployment` | `grafana/loki:3.3.2`, port 3100 |
| `Service` | ClusterIP, port 3100 |

Retention'ı **şimdi** belirleyin, sonra değil:

```yaml
    limits_config:
      retention_period: 168h        # 7 gun
    compactor:
      retention_enabled: true
```

7 gün eğitim için makul. Üretimde bu sayı iki şeyden çıkar: yasal saklama
yükümlülüğü ve depolama bütçesi. "Sonra karar veririz" denen sistemlerde
disk dolduğunda karar disk tarafından verilir.

```bash
kubectl apply -f loglama/40-loki.yaml
kubectl -n izleme rollout status deploy/loki
```

#### 4. Promtail'i kurun

Promtail her düğümden log toplar. **Hangi workload türü olmalı?**
Gün 7 Modül 2'de bu tabloyu doldurmuştunuz — cevap `DaemonSet`.

`loglama/41-promtail.yaml` yazın. Kritik bölümler:

**a) `pipeline_stages`** — ham satırı işler:

```yaml
        pipeline_stages:
          # Container calisma zamani her satiri kendi bicimine sarar; once onu ac.
          - cri: {}
          # Uygulama JSON log yaziyor; alanlari cikar.
          - json:
              expressions:
                level: level
                component: component
                correlation_id: correlation_id
          # SADECE level ve component label olur.
          - labels:
              level:
              component:
```

`correlation_id` `json` bloğunda çıkarılıyor ama `labels` bloğuna
**konmuyor**. Ayrıntısı adım 7'de.

**b) `relabel_configs`** — Kubernetes meta verisini label'a çevirir:

```yaml
        relabel_configs:
          - source_labels: [__meta_kubernetes_pod_node_name]
            target_label: node
          - source_labels: [__meta_kubernetes_namespace]
            target_label: namespace
          - source_labels: [__meta_kubernetes_pod_name]
            target_label: pod
          - source_labels: [__meta_kubernetes_pod_label_app]
            target_label: app
          # Yalnizca bu iki namespace toplanir.
          - source_labels: [__meta_kubernetes_namespace]
            action: keep
            regex: "ctech|izleme"
```

Son blok maliyet kararıdır: cluster'daki her şeyi toplamak gerekmez.

Promtail'in log dosyalarını okuyabilmesi için ClusterRole (`pods` üzerinde
`get,list,watch`) ve düğüm dizinlerini mount eden `hostPath` volume'ları
gerekir.

```bash
kubectl apply -f loglama/41-promtail.yaml
kubectl -n izleme get pods -l app=promtail -o wide
```

Düğüm sayısı kadar pod görmelisiniz. DaemonSet'in tanımı budur.

#### 5. Log aktığını doğrulayın

```bash
kubectl -n izleme port-forward svc/loki 3100:3100 &
curl -s "http://localhost:3100/loki/api/v1/labels" | python3 -m json.tool
```

Beklenen label listesi: `app`, `component`, `container`, `level`,
`namespace`, `node`, `pod`.

Trafik üretin ve gelmesini bekleyin:

```bash
for i in $(seq 1 20); do curl -s -o /dev/null http://localhost:30080/api/products; done
```

#### 6. Logları sorgulayın

LogQL iki parçadan oluşur: **stream seçici** (`{}` içinde, label'lar) ve
**satır filtresi** (`|=`, `!=`, `|~`).

```bash
SORGU='{namespace="ctech",app="api"}'
curl -s -G "http://localhost:3100/loki/api/v1/query_range" \
  --data-urlencode "query=${SORGU}" \
  --data-urlencode "limit=5" | python3 -m json.tool | head -30
```

Birkaç sorgu deneyin:

| Amaç | LogQL |
|---|---|
| Yalnızca hatalar | `{namespace="ctech",level="error"}` |
| Belirli bileşen | `{namespace="ctech",component="orders"}` |
| Metin araması | `{namespace="ctech"} \|= "correlation_id"` |
| Hariç tutma | `{namespace="ctech",app="api"} != "/health"` |
| JSON alanına göre | `{namespace="ctech"} \| json \| duration_ms > 500` |
| **Log tabanlı metrik** | `sum(rate({namespace="ctech",level="error"}[5m]))` |

Son satır önemlidir: **log'dan metrik üretilebilir.** Uygulamanız bir
metrik yaymasa bile hata oranını loglardan hesaplayabilirsiniz. Modül 3'te
Prometheus ile aynı sayıyı doğrudan uygulamadan alacaksınız; ikisini
karşılaştırın.

```bash
curl -s -G "http://localhost:3100/loki/api/v1/query" \
  --data-urlencode 'query=sum(count_over_time({namespace="ctech",app="api"}[5m]))' \
  | python3 -c "import sys,json;d=json.load(sys.stdin);print('son 5 dk log satiri:', d['data']['result'])"
```

#### 7. Kardinalite tuzağını görün

`correlation_id` neden label değil?

Her label kombinasyonu Loki'de ayrı bir **stream** açar. Şu an:

```bash
curl -s "http://localhost:3100/loki/api/v1/label/app/values" | python3 -m json.tool
curl -s "http://localhost:3100/loki/api/v1/label/level/values" | python3 -m json.tool
```

`app` 4 değer, `level` 4 değer, `namespace` 2 değer, `pod` ~10 değer.
Kombinasyon sayısı yönetilebilir.

`correlation_id` label olsaydı: **her istek yeni bir stream.** Günde bir
milyon istek, bir milyon stream. Loki'nin indeksi belleğe sığmaz ve sistem
çöker.

Peki correlation ID'ye göre nasıl arayacaksınız? **Satır filtresiyle:**

```bash
curl -s -G "http://localhost:3100/loki/api/v1/query_range" \
  --data-urlencode 'query={namespace="ctech"} |= "6f2c1e"' \
  --data-urlencode "limit=10" | python3 -m json.tool | head -20
```

Label indekslenir, satır içeriği taranır. Loki'nin tasarım tercihi budur:
**az sayıda label indeksi + hızlı içerik taraması.**

**Kural:** Label sayısı sabit ve küçük olmalı. Değer kümesi kullanıcı
girdisiyle büyüyorsa (ID, e-posta, URL yolu) label olmaz.

#### 8. Kişisel veri maskeleme

Loglarınıza ne yazdığınıza bakın:

```bash
kubectl -n ctech logs -l app=api --tail=30 | grep -iE "email|password|token|card" || echo "temiz"
```

Şu an temiz. Ama bir gün biri hata ayıklarken tüm istek gövdesini loglar
ve o gün müşteri verisi log sisteminize düşer. Log sistemine giren veri
**geri alınamaz** — yedeklerde, indekslerde, ekran görüntülerinde kalır.

İki savunma katmanı:

1. **Uygulamada**: log kütüphanesinde hassas alanlar maskelenir.
   Ctech Store'un logger'ında bu var mı, bakın:

   ```bash
   grep -n "mask\|redact\|gizle" api/src/logger.js || echo "maskeleme yok"
   ```

2. **Toplama katmanında**: Promtail `replace` aşamasıyla desen maskeler.
   `pipeline_stages` içine ekleyin:

   ```yaml
          # Log satirinda e-posta gorunurse maskele. Son savunma hatti;
          # asil cozum uygulamada loglamamaktir.
          - replace:
              expression: '([a-zA-Z0-9._%+-]+)@([a-zA-Z0-9.-]+)'
              replace: '***@${2}'
   ```

**Çalışma kâğıdına yazın:** Uygulamada mı toplama katmanında mı maskelemek
daha doğru? İkisi de yapılırsa hangisi hangisinin yedeğidir?

#### 9. Üçüncü ayak: trace

Bugün log ve metrik kuruyorsunuz. Üçüncüsü **trace**'tir ve bu labın
kapsamı dışında ama neyin eksik kaldığını bilin.

Ctech Store'da bir isteğin correlation ID'si var; loglara bakarak isteğin
hangi bileşenlerden geçtiğini **çıkarabilirsiniz**. Bir trace bunu
çıkarmanıza gerek bırakmaz:

| | Correlation ID + log | Distributed tracing |
|---|---|---|
| İsteğin geçtiği bileşenler | Loglardan çıkarırsınız | Doğrudan görürsünüz |
| Her adımın süresi | Log zaman damgalarından hesaplarsınız | Span süresi olarak hazır |
| Nerede zaman kaybedildi | Elle karşılaştırma | Şelale grafiğinde bakarsınız |
| Maliyet | Zaten log yazıyorsunuz | Enstrümantasyon + ayrı altyapı |

Üç servisli bir sistemde correlation ID yeter. Otuz servisli bir sistemde
yetmez — OpenTelemetry ile enstrümantasyon ve Tempo/Jaeger gibi bir
backend gerekir.

`OBSERVABILITY-NOTU.md` dosyasına yazın: sizin sisteminizde trace ne zaman
gerekli olur? Hangi somut soruyu cevaplayamadığınızda?

#### 10. Commit edin

```bash
kill %1
cd ~/ctech-store
git add loglama/ izleme/ OBSERVABILITY-NOTU.md
git commit -m "feat(observability): loki ve promtail ile merkezi log"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-10/dogrula.sh 1
```

Şunlara cevap verebilmelisiniz:

1. Promtail neden DaemonSet? Deployment olsaydı ne olurdu?
2. `correlation_id` label olsaydı somut olarak ne bozulurdu?
3. Loki içeriği indekslemiyorsa metin araması nasıl çalışıyor?
4. Retention'ı 7 gün seçtiniz. Bu sayı neyden çıkar?
5. Log ile trace arasındaki fark, hangi soruda ortaya çıkar?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| Promtail `CrashLoopBackOff` | ClusterRole eksik ya da `hostPath` mount edilmemiş |
| Loki'de hiç stream yok | `relabel_configs` içindeki `keep` regex'i namespace'inizi dışlıyor |
| `level` label'ı boş | Uygulama JSON log yazmıyor ya da `json` stage alan adı yanlış |
| Sorgu boş dönüyor | Zaman aralığı; `query_range` varsayılan olarak son 1 saate bakar |
| `too many outstanding requests` | Sorgu çok geniş; stream seçicisini daraltın |

### Bitirdiyseniz

Bir sonraki labda bu altyapıyı gerçek bir olayda kullanacaksınız.

Erken bitirdiyseniz: `loglama/40-loki.yaml` içindeki retention'ı 24 saate
düşürüp compactor loglarını izleyin. Eski verinin gerçekten silindiğini
gözleyin — çoğu ekip retention ayarını yazar ama çalıştığını hiç doğrulamaz.
