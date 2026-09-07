# Olay senaryosu - egitmen cozumu

**Tek cumlelik kok neden:** `api` servisinin redis cagrilarinin yaklasik %20'si
500 ms zaman asimina dusuyor; urun listesi uc noktasi cache hatasini yakalamadigi icin
bunu genel bir 500 olarak disari veriyor.

## Ariza nasil enjekte edildi

`api-ayar` ConfigMap'inde `CHAOS_REDIS_TIMEOUT_PCT=20`. Uygulama bu degeri okuyup
redis komutlarinin %20'sinde once `REDIS_COMMAND_TIMEOUT_MS` kadar bekler, sonra hata firlatir.

## Neden ilk bakilan yer yanlis yeri gosteriyor

`GET /api/products` bir **urun listeleme** uc noktasidir. Hata alindiginda ilk akla gelen
veri tabanidir. Uygulamanin kendi hata satiri da bunu duzeltmez:

```json
{"level":"error","component":"products","correlation_id":"olay-4",
 "message":"failed to list products","error":"timeout"}
```

`error: "timeout"` hangi bagimliligin zaman asimina dustugunu **soylemez**.
Katilimcilarin cogu buradan postgres'e gider. Postgres saglikli oldugu icin
10-15 dakika kaybederler. Bu kayip senaryonun amacinin bir parcasidir.

## Mufredattaki yeri

Bu senaryo Gun 10 Modul 2'tur ve **Gun 10 Modul 1'den (log toplama) sonra, Gun 10 Modul 3'ten
(izleme) once** calisir. Yani katilimcinin elinde o an yalnizca **loglar**
vardir; Prometheus henuz kurulu degildir.

Bu bilincli bir siralama. Katilimci kok nedeni logla bulur, sonra ogleden
sonra ayni olayi iki dakikada gosterecek metrikleri ve alarmi kurar.
Gunun sonunda su soruyu sorun: "Sabah 30 dakikada bulduğunuz seyi
ogleden sonra kac dakikada bulurdunuz?"

Asagidaki akista Prometheus adimlari **Gun 10 Modul 3 sonrasi** icin verilmistir;
Gun 10 Modul 2 sirasinda 1. ve 2. adimin yerine log tabanli karsiliklarini kullanin
(her adimin altinda verildi).

## Dogru teshis akisi

### 1. Etkiyi olcun (5 dk)

**Gun 10 Modul 2 sirasinda (yalnizca log):**

```bash
kubectl -n ctech logs -l app=api --tail=2000 --prefix \
  | grep '"component":"http"' \
  | sed -n 's/.*"path":"\([^"]*\)".*"status":\([0-9]*\).*/\2 \1/p' \
  | sort | uniq -c | sort -rn | head
```

Bu sayim hangi yolun kac kez hangi kodu dondurdugunu verir.
Beklenen: 500'ler yalnizca `/api/products` yolunda.

Grafana kuruluysa ayni sonucu LogQL ile alirsiniz:

```
sum by (status) (count_over_time({namespace="ctech", app="api"} | json | path="/api/products" [5m]))
```

**Gun 10 Modul 3 sonrasi (metrik):**

```promql
sum(rate(ctech_http_request_errors_total[5m])) by (route)
```

```promql
sum(rate(ctech_http_requests_total{status="500"}[5m]))
  / sum(rate(ctech_http_requests_total[5m]))
```

Beklenen: hata yalnizca `/api/products` rotasinda, oran yaklasik %20.
`/api/orders` ve `/health` temiz. Bu, sorunun tum uygulamada degil **tek bir yolda**
oldugunu gosterir.

### 2. Gecikme dagilimina bakin (5 dk)

**Gun 10 Modul 2 sirasinda (yalnizca log):** her istegin suresi log satirinda yazar.

```bash
kubectl -n ctech logs -l app=api --tail=2000 \
  | grep '"path":"/api/products"' \
  | sed -n 's/.*"status":\([0-9]*\).*"duration_ms":\([0-9.]*\).*/\1 \2/p' \
  | sort -n | awk '{print $1, $2}' | uniq -c | head -20
```

Beklenen: 200 donen istekler 2-5 ms, 500 donenler 550 ms civari.
**Sabit bir sure** rastgele yavaslama degil, bir zaman asimi ayarinin imzasidir.

**Gun 10 Modul 3 sonrasi (metrik):**

```promql
histogram_quantile(0.95,
  sum(rate(ctech_http_request_duration_seconds_bucket{route="/api/products"}[5m])) by (le))
```

Beklenen: p95 yaklasik 550 ms, p50 birkac ms. Iki tepeli dagilim.
Basarili istekler hizli, basarisizlar tam olarak zaman asimi suresi kadar suruyor.
**Sabit bir sure** rastgele yavaslama degil, bir zaman asimi ayarinin imzasidir.

### 3. Bagimliliklari eleyin (5 dk)

```bash
kubectl -n ctech exec deploy/postgres -- pg_isready -U ctech -d ctech
kubectl -n ctech exec deploy/postgres -- psql -U ctech -d ctech -c "select count(*) from products;"
kubectl -n ctech top pods
```

Postgres saglikli, sorgu hizli, kaynak tuketimi normal. Bu adim "veri tabani suclu"
hipotezini **kanitla** eler.

### 4. Bir correlation id yakalayin (5 dk)

```bash
./araclar/olay-log-ara.sh --hatalar
```

Sonra tek bir kimligin tam izini alin:

```bash
./araclar/olay-log-ara.sh <correlation-id>
```

Gercek cikti:

```json
{"ts":"...","level":"warn","component":"cache","correlation_id":"olay-4",
 "message":"redis GET timed out","key":"products:all","timeout_ms":500}
{"ts":"...","level":"error","component":"products","correlation_id":"olay-4",
 "message":"failed to list products","error":"timeout"}
{"ts":"...","level":"info","component":"http","correlation_id":"olay-4",
 "message":"request completed","method":"GET","path":"/api/products",
 "status":500,"duration_ms":556.34}
```

Kok neden bu ucluden birincisindedir: **`component: cache`**, redis GET zaman asimi.
Basarili bir istegin izinde bu satir yoktur ve sure 2-3 ms'dir.

Ogretilecek kural: **hata satirini degil, ayni correlation id'ye ait ILK uyariyi ara.**

### 5. Dogrulayin (5 dk)

```promql
sum(rate(ctech_cache_operations_total[5m])) by (result)
```

`result="timeout"` serisi hata oraniyla birebir ortusur. Redis'in kendisi saglikli:

```bash
kubectl -n ctech exec deploy/redis -- redis-cli ping        # PONG
kubectl -n ctech exec deploy/redis -- redis-cli info stats | head
```

Yani redis calisiyor; sorun **istemci tarafindaki zaman asimi davranisi ve
uygulamanin bu hatayi ele alis bicimi.**

## Ipucu merdiveni (egitmen icin)

Sirayla verin, atlamayin.

| Dakika | Ipucu |
|---|---|
| 15 | "Hata butun uc noktalarda mi, yoksa birinde mi? Once bunu olcun." |
| 22 | "Basarisiz isteklerin suresi ne kadar? Hepsi ayni mi?" |
| 30 | "Postgres'in sagliklı oldugunu nasil kanitladiniz? Kanitladiysaniz geriye ne kaldi?" |
| 35 | "Hatali bir istegin correlation id'sini alin ve TUM loglarda arayin." |
| 40 | "component alanina bakin. products'tan once konusan bilesen hangisi?" |

## Kalici cozum onerileri

Katilimcilardan en az ikisini beklemeliyiz.

1. **Cache hatasi istegi dusurmemeli.** Urun listesi cache'siz de dondurulebilir.
   `api/src/routes/products.js` icinde cache cagrisi ayri bir `try/catch` icine alinmali:

```js
let cached = null;
try {
  cached = await cache.get(CACHE_KEY);
} catch (err) {
  logger.warn('products', 'cache atlandi', { error: err.message });
}
if (cached) {
  return res.json({ source: 'cache', items: cached });
}
```

2. **Hata mesaji hangi bagimliligin dustugunu soylemeli.** `error: "timeout"` yerine
   `dependency: "redis", operation: "GET"` gibi alanlar eklenmeli.

3. **Cache icin devre kesici (circuit breaker).** Ust uste N zaman asiminda cache
   bir sure tamamen atlanmali; her istekte 500 ms beklemek kullaniciya yansiyor.

4. **Alarm.** `ctech_cache_operations_total{result="timeout"}` icin uyari kurali;
   bu olayin musteri sikayetinden once fark edilmesini saglar.

## Ortami toparlama

```bash
./senaryolar/olay-senaryosu/durdur.sh
```
