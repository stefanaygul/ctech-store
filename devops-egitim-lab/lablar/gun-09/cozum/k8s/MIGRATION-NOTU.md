# Geriye uyumlu şema değişikliği notu

Gün 9 Modül 1 labının çıktısı.

## Kural

**Şema değişikliği ile kod değişikliği aynı dağıtımda olmaz.**

Rolling update sırasında iki sürüm aynı anda canlıdır. Blue/green'de geçiş
anlıktır ama rollback sonrası eski kod yeni şemayla karşılaşır. Her iki
durumda da şema, **her iki kod sürümünü** desteklemek zorundadır.

Rollback kodu geri alır, `ALTER TABLE`'ı almaz.

## Örnek: `orders` tablosuna `indirim_kodu` eklemek

| Adım | Ne yapılır | Canlı olabilecek sürümler | Geri alınabilir mi |
|---|---|---|---|
| 1 | `ALTER TABLE orders ADD COLUMN indirim_kodu TEXT NULL;` | v1 | Evet, sütun kimseyi etkilemiyor |
| 2 | v2 dağıt: sütunu yazar, boş gelmesini tolere eder | v1 ve v2 | Evet, v1 sütunu görmezden gelir |
| 3 | Geriye dönük veriyi doldur (batch job) | v1 ve v2 | Evet |
| 4 | v1 tamamen gittikten sonra `ALTER TABLE orders ALTER COLUMN indirim_kodu SET NOT NULL;` | v2 | Hayır — bu noktadan sonra v1'e dönülemez |

Dördüncü adım en az bir dağıtım döngüsü **beklendikten** sonra yapılır.
Acelesi yoktur; erken yapılan tek şey rollback yolunu kapatmaktır.

## Sütun silmek

Aynı mantık ters yönde çalışır ve daha risklidir:

1. Kodu sütunu **okumayacak** hale getir, dağıt
2. Kodu sütuna **yazmayacak** hale getir, dağıt
3. En az bir sürüm döngüsü bekle
4. Sütunu düşür

Sütunu ikinci adımda düşürürseniz, rollback yaptığınız anda üretim çöker.

## Kontrol listesi

Her şema değişikliği merge request'inde şu soruların cevabı yazılı olmalı:

- [ ] Bu değişiklik eski kod sürümüyle uyumlu mu?
- [ ] Rollback yapılırsa veri kaybı olur mu?
- [ ] Migration ne kadar sürer, tabloyu kilitler mi?
- [ ] Geri alma (down) adımı yazıldı mı ve denendi mi?
