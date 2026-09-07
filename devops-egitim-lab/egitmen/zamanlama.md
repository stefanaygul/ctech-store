# Zamanlama ve tampon planı

Günde 6 saat ders vardır. Yapı her gün aynıdır: **4 modül, her modülde
anlatım + lab.**

```
6 saat = 360 dk
  - 45 dk  ara (2 × 15) + öğle payı
  - 25 dk  açılış, kapanış, doğrulama
  ------
  290 dk  dört modüle bölünür: modül başına ~72 dk
           yaklaşık 40 dk lab, 32 dk anlatım
```

Lab süreleri **bağlayıcı değil, tavan**dır. Materyaller sürenin yaklaşık
yüzde 70'inde bitecek şekilde tasarlandı; kalanı hata ayıklama ve soru payıdır.

## Günlük iskelet

| Saat | Ne | Süre |
|---|---|---|
| 09:00 - 09:15 | Açılış, dünün `dogrula.sh` kontrolü | 15 dk |
| 09:15 - 09:55 | **Modül 1** anlatım (+ demo varsa) | 40 dk |
| 09:55 - 10:35 | Modül 1 labı | 40 dk |
| 10:35 - 10:50 | Ara | 15 dk |
| 10:50 - 11:30 | **Modül 2** anlatım | 40 dk |
| 11:30 - 12:15 | Modül 2 labı | 45 dk |
| 12:15 - 13:10 | Öğle | 55 dk |
| 13:10 - 13:50 | **Modül 3** anlatım | 40 dk |
| 13:50 - 14:25 | Modül 3 labı | 35 dk |
| 14:25 - 14:40 | Ara | 15 dk |
| 14:40 - 15:20 | **Modül 4** anlatım | 40 dk |
| 15:20 - 16:00 | Modül 4 labı | 40 dk |
| 16:00 - 16:15 | Kapanış, `dogrula.sh` | 15 dk |

Her günün `OKUBENI.md` dosyasında o güne özel bir akış önerisi vardır;
lab süreleri günden güne 25-45 dk arasında değişir.

## Gün gün lab süresi dağılımı

| Gün | M1 | M2 | M3 | M4 | Lab toplamı | Anlatıma kalan |
|---|---|---|---|---|---|---|
| 1 | 40 | 40 | 35 | 30 | 145 dk | 145 dk |
| 2 | 40 | 40 | 40 | 35 | 155 dk | 135 dk |
| 3 | 40 | 40 | 35 | 40 | 155 dk | 135 dk |
| 4 | 30 | 40 | 45 | 40 | 155 dk | 135 dk |
| 5 | 35 | 40 | 40 | 35 | 150 dk | 140 dk |
| 6 | 30 | 40 | 45 | 40 | 155 dk | 135 dk |
| 7 | 35 | 40 | 40 | 45 | 160 dk | 130 dk |
| 8 | 40 | 45 | 30 | 40 | 155 dk | 135 dk |
| 9 | 45 | 45 | 25 | 45 | 160 dk | 130 dk |
| 10 | 40 | 45 | 40 | 40 | 165 dk | 125 dk |

Gün 9 ve 10 en sıkışık günlerdir. İkisinde de bir modül kısaltılabilir:

- **Gün 9 Modül 3** (DevSecOps kavramlar) tamamen belge yazma işidir;
  tablolardan biri eve ödev verilebilir.
- **Gün 10 Modül 4**'ün SLO hesabı ve postmortem bölümü grupça birlikte
  yapılabilir, herkesin ayrı yazmasına gerek yok.

## Beklemeli adımlar — bunları anlatıma denk getirin

Bu adımlarda katılımcı bekler. Beklerken anlatım yapın, boş geçmeyin.

| Gün | Adım | Süre | Sebep |
|---|---|---|---|
| 1 | `npm ci` ilk kurulum | 1-2 dk | Paket indirme |
| 2 | İlk imaj build | 2-4 dk | Temel imaj çekme |
| 3 | Multi-stage ilk build | 3-5 dk | İki aşamalı derleme |
| 3 | Trivy DB indirme | 1-3 dk | İlk çalıştırmada |
| 4 | Runner kaydı + ilk pipeline | 3-5 dk | Imaj çekme |
| 5 | SonarQube ilk açılış | 3-6 dk | Elasticsearch başlatma |
| 5 | İlk analiz | 2-4 dk | Tam tarama |
| 6 | Hedef container'ların systemd'si | 1-2 dk | Servis başlatma |
| 6 | `npm ci --omit=dev` + tar | 1-2 dk | Paket üretimi |
| 7 | k3s kurulumu | 3-6 dk | İkili indirme, ilk açılış |
| 7 | İlk pod'ların ayağa kalkması | 2-4 dk | İmaj çekme |
| 8 | PVC bağlanması | 1-2 dk | Provisioner |
| 8 | HPA'nın ilk metriği okuması | 1-2 dk | metrics-server örnekleme |
| 9 | Argo CD kurulumu | 3-6 dk | Yedi bileşen |
| 9 | Trivy imaj taraması | 1-3 dk | Katman analizi |
| 10 | İzleme yığınının ayağa kalkması | 4-8 dk | Altı bileşen |
| 10 | Alarmın `pending`den `firing`e geçmesi | 2-4 dk | `for:` süresi |

Son satır **labın konusudur**, kayıp zaman değil. Katılımcı `for:` süresinin
ne işe yaradığını beklerken öğrenir.

## Tampon kullanımı

Her günün sonunda 15-25 dakika tampon vardır. Öncelik sırası:

1. **Doğrulamayı herkese çalıştırın.** Kırmızı kalan varsa ertesi gün
   yakalama betiğiyle başlar; bunu gün sonunda bilmek gerekir.
2. Takılan katılımcıları bitirin.
3. "Bitirdiyseniz" bölümlerini yapan olduysa paylaştırın.

Tampon yetmiyorsa **lab kesilir, anlatım kesilmez**. Yetişemeyen katılımcı
ertesi gün `gun-NN-baslangic.sh` ile yakalar; kaçırdığı anlatımı yakalayamaz.

## Kurulumu güne yaymayın

Gün 7 (k3s) ve Gün 10 (izleme yığını) kurulum ağırlıklıdır. İkisinde de
**ilk 20 dakikada herkesin ayakta olduğunu görün**. Ayakta olmayan bir
katılımcı o günün tamamını kaybeder.

Gün başında imajları önceden çektirin:

```bash
# ortam/on-cekme-listesi.txt icindeki imajlar
while read -r i; do [ -n "$i" ] && docker pull "$i"; done < ~/lab/ortam/on-cekme-listesi.txt
```
