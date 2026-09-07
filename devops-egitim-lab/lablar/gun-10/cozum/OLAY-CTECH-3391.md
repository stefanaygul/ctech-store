# Olay bulgusu: CTECH-3391

Gün 10 Modül 2 labının çıktısı.

## 1. Belirti

Ürün listesi uç noktası (`GET /api/products`) isteklerin bir bölümünde
HTTP 500 dönüyor. Ölçüm:

```
30 istek atıldı, 5'i 500 döndü  -> %17
```

Sayfa yenilendiğinde genelde düzeliyor, çünkü hata her istekte değil bir
oranda oluşuyor. Sipariş oluşturma ve ödeme uç noktaları etkilenmiyor.

## 2. Etki

| Ölçüm | Değer |
|---|---|
| Etkilenen uç nokta | `GET /api/products` (mağaza ana sayfası) |
| Hata oranı | ~%17-20 |
| Başlangıç | Bir önceki akşam yapılan yapılandırma değişikliği |
| Etkilenmeyen | `/api/orders`, `/api/version`, `/health`, `/ready` |

`/ready` uç noktası `READY` döndüğü için cluster açısından her şey sağlıklı
görünüyordu — bu yüzden hiçbir probe ve hiçbir alarm tetiklenmedi.

## 3. Kök neden

`api` servisinin redis çağrılarının yaklaşık %20'si `REDIS_COMMAND_TIMEOUT_MS`
(500 ms) sınırında zaman aşımına düşüyor; ürün listesi uç noktası cache
hatasını yakalamadığı için bunu genel bir HTTP 500 olarak dışarı veriyor.

Yani asıl kusur ikilidir:

1. Cache katmanı zaman aşımına düşüyor (tetikleyici).
2. **Uygulama cache hatasını ölümcül sayıyor** (asıl kusur). Cache bir
   hızlandırma katmanıdır; düştüğünde veri tabanından okunmalıydı.

## 4. Kanıt

```json
{"ts":"2026-09-06T20:42:16.908Z","level":"error","component":"products",
 "correlation_id":"6b4008005b590eaa9937bfc9212f4b7d",
 "message":"failed to list products","error":"timeout"}
```

Aynı correlation ID ile alınan tam iz, isteğin `http` bileşeninden
`products` bileşenine geçtiğini ve orada 500 ms sonra `timeout` ile
sonlandığını gösteriyor. Postgres tarafında hiçbir hata satırı yok:

```
kubectl -n ctech exec deploy/ctech-postgres -- psql -U ctech -d ctech -c 'select count(*) from products'
 count
-------
     5
```

Yapılandırma kanıtı:

```
CHAOS_REDIS_TIMEOUT_PCT: "20"
REDIS_COMMAND_TIMEOUT_MS: "500"
```

## 5. Kalıcı çözüm önerisi

| # | Öneri | Neden |
|---|---|---|
| 1 | `products.js` içinde cache çağrısını `try/catch` ile sarmalayıp hata durumunda veri tabanından oku | Cache düştüğünde servis düşmemeli |
| 2 | Hata mesajına bağımlılık adını ekle: `error: "redis timeout"` | `error: "timeout"` teşhiste 10-15 dakika kaybettirdi |
| 3 | `ctech_cache_operations_total{result="timeout"}` metriği için alarm | Bugün olayı müşteri hizmetleri bildirdi |
| 4 | Cache çağrısı için devre kesici (circuit breaker) | Sürekli zaman aşımına düşen cache'e istek atmayı bırak |

İkinci madde en ucuz ve en yüksek etkili olanıdır.

## Teşhiste kaybedilen zaman

`error: "timeout"` mesajı hangi bağımlılığın zaman aşımına düştüğünü
söylemediği için ilk olarak veri tabanına bakıldı. Postgres sağlıklı
olduğu için buradan geri dönüldü. Bu kayıp, hata mesajının bağımlılık
adını taşımamasından kaynaklandı.
