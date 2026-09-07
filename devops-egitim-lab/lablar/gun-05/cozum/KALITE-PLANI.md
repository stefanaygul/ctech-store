# Kalite kapısı benimseme planı

Gün 5 Modül 4 labının çıktısı.

## Aşama 1 — Raporla (hafta 1-2)

- Kapı çalışır, sonucu gösterir, build'i kırmaz (`allow_failure: true`)
- Merge request'te sonuç yorumu görünür
- Amaç: ekibin sayıyı görmesi ve tartışması

## Aşama 2 — Uyar (hafta 3-4)

- Kapı kırmızıysa merge request'te uyarı, merge engellenmez
- Haftalık kalite toplantısında bulgular gözden geçirilir
- Amaç: alışkanlık oluşması

## Aşama 3 — Blokla (hafta 5 ve sonrası)

- Kapı kırmızıysa merge edilemez
- `Settings > Merge requests > Pipelines must succeed` açık
- Amaç: yeni teknik borç birikmemesi

## Eşikler

| Metrik | Başlangıç | Hedef | Ne zaman |
|---|---|---|---|
| Coverage on New Code | %40 | %60 | 8. hafta |
| Duplicated Lines on New Code | %5 | %3 | 6. hafta |
| New Violations | > 5 | 0 | 5. hafta |
| Security Rating on New Code | A | A | 1. hafta (baştan sıkı) |
| Reliability Rating on New Code | A | A | 1. hafta |

Güvenlik ve güvenilirlik eşikleri baştan sıkıdır; kademeli benimseme
yalnızca coverage ve duplication için geçerlidir.

## "Gate'i geçici olarak kapatalım" baskısına yanıt

1. Kapıyı kapatmak yerine **tek bir bulguyu** gerekçeli olarak
   "won't fix" işaretleyin. Karar kayıtlı olur, kim verdiği bellidir.
2. Acil üretim düzeltmesi için ayrı bir hotfix akışı tanımlayın;
   kapı orada da çalışsın ama onay mekanizması farklı olsun.
3. Kapı üç kez üst üste "haksız yere" kırıyorsa sorun kapıdadır,
   eşiği ekiple yeniden konuşun.

Kapıyı bir kez kapatan ekip bir daha açmaz. Bu yüzden kapatma değil,
istisna mekanizması kurulur.

## Technical debt

| Bulgu | Tahmini iş | Hangi sprint |
|---|---|---|
| `products.js` SQL injection | 2 saat | Bu sprint (güvenlik) |
| `orders.js` cognitive complexity | 1 gün | Gelecek sprint |
| Kopyalanmış doğrulama bloğu | 3 saat | Gelecek sprint |
| `orders.js` ve `products.js` coverage | 3 gün | Backlog, planlanacak |

Teknik borç backlog'da bir kalem olarak durur ve sprint planlamasına girer.
"Bir gün hallederiz" bir plan değildir.
