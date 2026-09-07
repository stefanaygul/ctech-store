# Postmortem: CTECH-3391 — Ürün listesinde aralıklı 500 hataları

**Durum:** Kapandı · **Şiddet:** Yüksek · **Yazan:** nöbetçi ekip

## Özet

Redis komutlarının yaklaşık %20'si zaman aşımına düştü; ürün listesi uç
noktası cache hatasını ölümcül saydığı için isteklerin ~%17'si HTTP 500
döndü. Yaklaşık 14 saat sürdü ve mağaza ana sayfasını kullanan tüm
müşterileri etkiledi.

## Zaman çizelgesi

| Saat | Ne oldu |
|---|---|
| 19:40 (D-1) | Yapılandırma değişikliği uygulandı, arıza başladı |
| 19:40 - 09:15 | Kimse fark etmedi. Hiçbir alarm çalmadı |
| 09:15 | Müşteri hizmetleri destek kaydı açtı (CTECH-3391) |
| 09:20 | Belirti doğrulandı, hata oranı ölçüldü (%17) |
| 09:25 | Veri tabanı incelendi — sağlıklı bulundu |
| 09:38 | Correlation ID ile tam iz alındı |
| 09:47 | Kök neden bulundu: redis zaman aşımı |
| 09:52 | Yapılandırma geri alındı, hata oranı sıfırlandı |

**Tespit süresi (TTD): 13 saat 35 dakika.** Çözüm süresi (TTR): 37 dakika.

İki sayı arasındaki fark bu postmortem'in asıl konusudur.

## Etki

| Ölçüm | Değer |
|---|---|
| Etkilenen istekler | ~%17 |
| Etkilenen uç nokta | `GET /api/products` |
| Süre | ~14 saat |
| Error budget tüketimi | 30 günlük %0,5 bütçenin yaklaşık %40'ı |

## Kök neden

Cache katmanı zaman aşımına düştüğünde uygulama bunu ölümcül hata sayıp
HTTP 500 döndürüyordu. Cache bir hızlandırma katmanıdır; düştüğünde veri
tabanından okunmalıydı.

## Ne iyi gitti

- Correlation ID sayesinde tam iz 3 dakikada çıkarıldı.
- Merkezi log altyapısı sayesinde pod'lar arasında arama yapmak gerekmedi.
- Geri alma tek bir ConfigMap değişikliğiydi ve 2 dakika sürdü.

## Ne kötü gitti

- **14 saat boyunca kimse fark etmedi.** Hata oranı için alarm yoktu.
- `error: "timeout"` mesajı bağımlılık adını taşımıyordu; teşhiste
  yaklaşık 13 dakika veri tabanına bakılarak kaybedildi.
- `/ready` probe'u cache'i kontrol ediyordu ama kısmi zaman aşımını
  yakalayamıyordu — her seferinde değil, %20 ihtimalle düşüyordu.

## Şanslıydık

- Arıza **ürün listesinde** oldu; ödeme akışında olsaydı doğrudan gelir
  kaybı olurdu.
- Oran %20'ydi. %80 olsaydı müşteri hizmetleri akşam saatinde bildirirdi
  ama etki çok daha büyük olurdu.
- Cache düşmesi veri kaybına yol açmadı; yalnızca okuma yolu etkilendi.
  Yazma yolunda olsaydı sipariş kaybı yaşanabilirdi.

## Aksiyonlar

| # | Aksiyon | Sahip | Tarih |
|---|---|---|---|
| 1 | Hata oranı alarmı ekle (`YuksekHataOrani`, %5, `for: 2m`) | platform | 2026-09-10 |
| 2 | Cache hata mesajına bağımlılık adını ekle | uygulama | 2026-09-12 |
| 3 | `products.js` cache hatasında veri tabanına düşsün | uygulama | 2026-09-19 |
| 4 | `ctech_cache_operations_total{result="timeout"}` alarmı | platform | 2026-09-10 |
| 5 | Cache çağrısı için devre kesici değerlendir | uygulama | 2026-10-01 |

Birinci madde bu olayın tekrarında tespit süresini 14 saatten 2 dakikaya
indirir. Diğerlerinden önce yapılmalıdır.

## Not

Bu postmortem **suçlamaz**. "Yapılandırmayı X yanlış değiştirdi" değil,
"yanlış yapılandırmanın fark edilmesini sağlayacak bir kontrol yoktu"
diye okunmalıdır. Amaç kişiyi değil sistemi düzeltmektir.
