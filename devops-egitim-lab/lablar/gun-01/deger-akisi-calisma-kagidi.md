# Deger akisi haritalama - calisma kagidi

Takim adi: ______________________   Tarih: ____________

Bu kagit Lab 1'de doldurulur. Teknik bir lab degildir; amac **bugunku surecin
gercek halini** cikarmaktir. Olmasi gerekeni degil, olani yazin.

---

## Bolum 1 - Sinirlari cizin (5 dk)

Haritanin nerede baslayip nerede bittigini yazin.

| | |
|---|---|
| Baslangic olayi | ornek: "Urun sahibi is talebini yazdi" |
| Bitis olayi | ornek: "Degisiklik son kullanicida calisiyor" |

Baslangic: ______________________________________________

Bitis: __________________________________________________

---

## Bolum 2 - Adimlari sirayla yazin (15 dk)

Her satir bir adim. Adim sayisini bastan sinirlamayin; ne varsa yazin.
Bekleme sureleri de bir satirdir ("QA ortami bosalmasi bekleniyor" gibi).

| # | Adim | Kim yapiyor | Islem suresi (IS) | Bekleme suresi (BS) | Ilk seferde dogru (%) |
|---|---|---|---|---|---|
| 1 |  |  |  |  |  |
| 2 |  |  |  |  |  |
| 3 |  |  |  |  |  |
| 4 |  |  |  |  |  |
| 5 |  |  |  |  |  |
| 6 |  |  |  |  |  |
| 7 |  |  |  |  |  |
| 8 |  |  |  |  |  |
| 9 |  |  |  |  |  |
| 10 |  |  |  |  |  |

**Islem suresi (IS):** o adimda fiilen calisilan sure.
**Bekleme suresi (BS):** is bir sonraki adimi bekleyerek gecirdigi sure.
**Ilk seferde dogru:** o adimdan cikan isin geri donmeden ilerleme yuzdesi.

---

## Bolum 3 - Toplamlari cikarin (5 dk)

| Olcu | Deger | Nasil hesaplanir |
|---|---|---|
| Toplam islem suresi | ______ | IS sutununun toplami |
| Toplam bekleme suresi | ______ | BS sutununun toplami |
| Toplam surec suresi | ______ | IS + BS |
| Akis verimliligi | ______ % | (Toplam IS / Toplam surec suresi) x 100 |
| Bileske ilk-seferde-dogru | ______ % | Tum yuzdelerin carpimi |

> Cogu takim akis verimliligini yuzde 5-15 arasinda bulur. Dusuk cikmasi normaldir;
> onemli olan **nerede** kaybedildigidir.

---

## Bolum 4 - Uc darbogazi isaretleyin (10 dk)

En cok bekleme ureten ya da en cok geri donus yaratan uc adimi secin.

| Sira | Adim # | Neden darbogaz | Kim/ne bekliyor |
|---|---|---|---|
| 1 |  |  |  |
| 2 |  |  |  |
| 3 |  |  |  |

---

## Bolum 5 - Egitimin hangi gunu hangi darbogaza dokunuyor (10 dk)

Asagidaki tabloyu kendi darbogazlarinizla eslestirin. Egitim boyunca bu kagida
geri donecegiz.

| Egitim gunu | Neyi degistiriyor | Sizin darbogaziniza dokunuyor mu |
|---|---|---|
| Gun 1 - surum kontrolu | Degisikligin izlenebilirligi, merge request |  |
| Gun 2-3 - container | "Bende calisiyor" farkinin ortadan kalkmasi |  |
| Gun 4 - CI | Elle derleme ve elle test tetikleme |  |
| Gun 5 - kalite kapisi | Kod incelemede gozden kacan sorunlar |  |
| Gun 6 - Ansible | Elle sunucu kurulumu, ortamlar arasi fark |  |
| Gun 7-8 - Kubernetes | Elle olceklendirme, elle yeniden baslatma |  |
| Gun 9 - GitOps ve guvenlik | Dagitim yetkisi, surum geri alma, guvenlik taramasi |  |
| Gun 10 - izleme | Sorunun musteriden once fark edilmesi |  |

---

## Bolum 6 - Tek cumlelik hedef (5 dk)

Egitim bitiminde bu cumleyi tekrar okuyacaksiniz.

> "Bugun bir kod degisikliginin uretime ulasmasi ______ suruyor.
> Bunu ______ sureye indirmek istiyoruz; en buyuk engel ______."

---

## Egitmen notu

- Bu atolye teknik degil. Laptop kapali, kagit acik calistirin.
- Sayilar tahminidir; kesinlik aranmaz. "Yaklasik 2 gun" yeterlidir.
- En sik hata: adimlari 4-5 satirda ozetlemek. Israrla "arada baska ne oluyor"
  diye sorun; gercek liste genelde 12-18 satirdir.
- Bolum 5 egitimin geri kalanina baglanti kurar; atlamayin.
- Sonuclari fotograflayin. Gun 10 sonunda ayni kagidi tekrar acacaksiniz.
