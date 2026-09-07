# Gün 1 · Modül 1 — DevOps nedir, ne değildir
## Lab: Değer akışı haritalama atölyesi

**Süre:** 40 dk · **Ön koşul:** yok · **Araç:** kalem ve kâğıt

### Modülden hatırlayın

- Değer akışı, kod yazıldıktan sonra üretime çıkana kadarki **tüm** adımlardır.
- Her adımın iki süresi vardır: işlem süresi ve bekleme süresi.
- Akış verimliliği = işlem süresi / toplam süre. Çoğu ekipte yüzde 5-15 çıkar.
- DORA'nın dört metriği bu haritadan okunur: lead time, deployment frequency,
  change failure rate, MTTR.

### Ne yapacaksınız

Kendi ekibinizin bugünkü sürecini kâğıt üzerinde haritalayacaksınız. Olması
gerekeni değil, olanı yazacaksınız. Bulduğunuz darboğazlar eğitimin kalan
dokuz gününe bağlanacak.

Bu lab teknik değildir. Laptopu kapatın.

### Başlamadan önce

Çalışma kâğıdının çıktısını alın, kişi başı bir kopya:

```
lablar/gun-01/deger-akisi-calisma-kagidi.md
```

Çıktı alamıyorsanız ekranda açın ve ayrı bir kâğıda elle yazın.

### Adımlar

#### 1. Grupları kurun (5 dk)

3-4 kişilik gruplara ayrılın. Her grupta süreci baştan sona bilen en az bir
kişi olsun. Her grup bir yazıcı seçsin; yazıcı konuşmaz, yalnızca yazar.

#### 2. Sınırları çizin (5 dk)

Çalışma kâğıdının **Bölüm 1**'ini doldurun.

En sık hata haritayı çok geniş tutmaktır. "Fikirden müşteriye" yerine
"iş talebi kabul edildi" ile "değişiklik üretimde çalışıyor" arasını alın.

#### 3. Adımları sırayla yazın (12 dk)

Çalışma kâğıdının **Bölüm 2**'sini doldurun. Üç kural:

- Her adım tek satır.
- Bekleme de bir adımdır. "QA ortamı boşalması bekleniyor" yazılır.
- Süreleri tahmin edin, ölçmeyin. "Yaklaşık 2 gün" yeterlidir.

Takıldığınızda tek soru sorun: **"Bu adım bittikten sonra iş nerede bekliyor?"**

Gerçek liste genelde 12-18 satırdır. Beş satırda bittiyse adımları birleştirmişsinizdir.

#### 4. Toplamları çıkarın (5 dk)

Çalışma kâğıdının **Bölüm 3**'ünü doldurun.

```
Akış verimliliği = (Toplam işlem süresi / Toplam süreç süresi) x 100
```

Örnek: toplam işlem 6 saat, toplam süreç 5 gün (40 saat) ise verimlilik yüzde 15.

#### 5. Üç darboğazı işaretleyin (8 dk)

Çalışma kâğıdının **Bölüm 4**'ünü doldurun. En çok bekleme üreten ya da en çok
geri dönüş yaratan üç adımı seçin.

"En zor adım" değil, **"işin en çok beklediği adım"**.

#### 6. Eğitime bağlayın (5 dk)

Çalışma kâğıdının **Bölüm 5** ve **Bölüm 6**'sını doldurun.
Her grup tek cümlelik hedefini yüksek sesle okusun.

Kâğıdı fotoğraflayın ve saklayın. Gün 10'un sonunda aynı kâğıdı tekrar açacağız.

### Kendinizi kontrol edin

Bu lab için otomatik doğrulama yoktur. Üç soruya evet diyebiliyorsanız tamamdır:

- Haritada en az 10 adım var mı?
- Bekleme süreleri işlem sürelerinden büyük mü? (Büyük olması normaldir.)
- Bölüm 6'daki cümleyi doldurdunuz mu?

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Harita 5 adımda bitti | Adımlar fazla birleştirildi | "Sonra iş nerede bekliyor" sorusunu tekrarlayın |
| Süreler konusunda anlaşılamıyor | Farklı iş türleri karıştırılıyor | Tek bir gerçek örnek seçin: "geçen ay yaptığımız şu değişiklik" |
| Grup sürece hâkim değil | Yanlış kişiler bir araya geldi | Grupları karıştırın |
| "Bizim sürecimiz zaten iyi" | Bekleme süreleri hesaba katılmıyor | Toplam süreyi takvim günü olarak ölçtürün |
| Tartışma çözüm önerilerine kaydı | Haritalama bitmeden çözüme geçildi | Önerileri ayrı bir park listesine yazdırın |

### Bitirdiyseniz

- İkinci bir değer akışı çıkarın: **acil üretim düzeltmesi**. Normal akıştan
  hangi adımlar atlanıyor? Atlanan adımlar neden normalde var?
- Her bekleme adımı için tek soru yanıtlayın: bu bekleme **teknik** bir
  kısıttan mı, yoksa **onay ve koordinasyon** kaynaklı mı? İkisinin çözümü farklıdır.
- DORA'nın dört metriğinden hangisini bugün ölçebiliyorsunuz? Ölçemediğiniz
  için hangi veriyi toplamanız gerekir?
