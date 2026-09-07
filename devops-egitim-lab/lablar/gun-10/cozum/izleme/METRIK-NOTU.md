# Metrik notu

Gün 10 Modül 3 labının çıktısı.

## RED, USE ve Four Golden Signals

| Metod | Neyi ölçer | Ctech Store'da sorgu |
|---|---|---|
| **RED** — Rate | Servise gelen istek hızı | `sum(rate(ctech_http_requests_total[5m]))` |
| **RED** — Errors | Başarısız istek oranı | `sum(rate(ctech_http_request_errors_total[5m])) / sum(rate(ctech_http_requests_total[5m]))` |
| **RED** — Duration | Gecikme dağılımı | `histogram_quantile(0.95, sum(rate(ctech_http_request_duration_seconds_bucket[5m])) by (le))` |
| **USE** — Utilization | Kaynağın doluluğu | `rate(container_cpu_usage_seconds_total[5m])` |
| **USE** — Saturation | Kuyruğa giren iş | `ctech_nodejs_eventloop_lag_p99_seconds` |
| **USE** — Errors | Kaynak seviyesi hata | OOMKill sayısı, `kube_pod_container_status_restarts_total` |

**Ayrım:** RED servisi **dışarıdan** ölçer — kullanıcının yaşadığı şey.
USE kaynağı **içeriden** ölçer — neden yaşadığı şey. RED size sorun
olduğunu, USE nedenini söyler. İkisi de gerekir.

**Four Golden Signals** (gecikme, trafik, hata, doygunluk) bu ikisinin
birleşimidir: ilk üçü RED'den, doygunluk USE'tan gelir.

## Neden ortalama değil p95

Ölçtüğümüz değerler:

```
ortalama gecikme : ~4 ms
p95 gecikme      : ~9 ms
```

Ortalama, en yavaş isteklerin varlığını gizler. Yüz istekten beşi 500 ms
sürse ortalama neredeyse hiç kıpırdamaz — ama o beş kullanıcı sistemi
"yavaş" olarak deneyimler. SLO'lar bu yüzden p95 veya p99 üzerinden yazılır.

## Node.js'te doygunluk

Node.js tek iş parçacıklıdır. Event loop gecikmesi doygunluğun doğrudan
göstergesidir:

```
ctech_nodejs_eventloop_lag_p99_seconds
```

Bu değer büyüyorsa CPU limiti yetmiyordur ya da bir işlem event loop'u
bloke ediyordur. HPA'nın CPU eşiğinden daha erken uyarı verir.

## Kurmadığımız exporter'lar

| Exporter | Hangi soruyu cevaplardı |
|---|---|
| `postgres-exporter` | **"Veri tabanı bağlantı havuzu doldu mu?"** — bugünkü metriklerle cevaplayamıyoruz |
| `redis-exporter` | "Cache isabet oranı ne? Bellek dolduğu için mi tahliye ediliyor?" |
| `node-exporter` | "Düğümde disk doluyor mu?" — USE metodunun asıl kaynağı |
| `kube-state-metrics` | "Kaç deployment eksik replica ile çalışıyor?" |
| `blackbox-exporter` | "Dışarıdan gerçekten erişilebiliyor muyuz?" |

İlki en acildir: bağlantı havuzu tükenmesi, uygulama metriklerinde yalnızca
"gecikme arttı" olarak görünür ve nedeni görünmez.

## Metrik neyi vermiyor

Modül 2'deki olayı metrik **daha hızlı** gösterdi: hata oranı, hangi uç
nokta, ne zamandan beri.

Ama kök nedeni vermedi. `ctech_cache_operations_total{result="timeout"}`
metriğini önceden tanımlamış olsaydık verirdi — yani metrik yalnızca
**önceden sormayı düşündüğünüz** soruları cevaplar. Log ise
düşünmediğiniz soruya sonradan bakma imkânı verir.

Monitoring bildiğiniz soruları sorar, observability bilmediklerinizi.
