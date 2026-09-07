# Observability notu

Gün 10 Modül 1 labının çıktısı.

## Üç ayak

| Ayak | Hangi soruya cevap verir | Bugün kurduk mu |
|---|---|---|
| **Log** | Ne oldu? Hangi hata mesajı? | Evet — Loki + Promtail |
| **Metrik** | Ne kadar, ne sıklıkta, ne kadar sürdü? | Evet — Prometheus |
| **Trace** | İstek hangi bileşenlerden geçti, nerede zaman kaybetti? | Hayır |

## Trace ne zaman gerekli olur

Bugün correlation ID ile log'lardan isteğin izini **çıkarabiliyoruz**. Üç
servisli bir sistemde bu yeter. Şu üç durumda yetmez:

1. **Servis sayısı 10'u geçtiğinde.** İzi elle birleştirmek dakikalar alır.
2. **Zaman kaybının yerini bulmak gerektiğinde.** Log zaman damgalarından
   çıkarma yapmak yerine span süresine bakmak gerekir.
3. **Asenkron akışlarda.** Kuyruğa giren bir iş, correlation ID taşınmazsa izini kaybeder.

Cevaplayamadığımız somut soru: *"`/api/orders` çağrısının 400 ms'sinin
kaçı veri tabanında, kaçı cache'te, kaçı bizim kodumuzda geçti?"*

Bu soru sıklaşırsa OpenTelemetry ile enstrümantasyon ve Tempo/Jaeger gibi
bir backend gerekir.

## Log platformu seçimi

**Loki seçildi.** Gerekçe: yalnızca label indeksler, depolama maliyeti
Elasticsearch'ün çok altında, Grafana ile aynı arayüzde. Karşılığında tam
metin arama yavaştır — ama bizim sorgularımız zaten `namespace` + `app`
ile daralıyor.

Elasticsearch'e geçiş gerekçesi olurdu: log üzerinde analitik sorgular
(agregasyon, facet) düzenli ihtiyaç haline gelirse.

## Retention

**7 gün.** İki şeyden çıktı:

- Yasal saklama yükümlülüğümüz yok (kişisel veri loglamıyoruz).
- Olayların çoğu 48 saat içinde fark ediliyor; 7 gün rahat pay bırakıyor.

Denetim gereksinimi doğarsa uzun süreli saklama ayrı bir arşiv katmanına
(nesne depolama) yazılır; Loki sıcak katman olarak kalır.

## Kişisel veri maskeleme

İki katman:

1. **Uygulamada** — asıl çözüm. Hassas alan hiç loglanmaz.
2. **Promtail'de** — son savunma hattı. `replace` aşamasıyla e-posta
   deseni maskelenir.

İkincisi birincisinin yedeğidir, yerine geçmez: Promtail yalnızca bildiği
deseni yakalar. Log sistemine giren veri geri alınamaz — yedeklerde,
indekslerde ve ekran görüntülerinde kalır.

## Kardinalite kuralı

Label sayısı sabit ve küçük olmalıdır. Değer kümesi kullanıcı girdisiyle
büyüyen hiçbir alan label olamaz: ID, e-posta, URL yolu, correlation ID.

`correlation_id` label olsaydı günde bir milyon istek bir milyon stream
açardı ve Loki'nin indeksi belleğe sığmazdı. Onun yerine satır filtresiyle
aranır: `{namespace="ctech"} |= "<id>"`.
