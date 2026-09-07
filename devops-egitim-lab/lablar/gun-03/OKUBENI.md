# Gün 3 — İleri Docker, Compose ve Image Yönetimi

**Müfredat amacı:** Üretim kalitesinde image üretmek ve kurumsal image
yönetimi disiplinini kurmak.

**Gün sonu çıktısı:** Registry'de taranmış, doğru etiketlenmiş, üretim
kalitesinde bir image.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Multi-stage build ve optimizasyon | [Multi-stage dönüşüm ve boyut düşüşü](LAB-1-multi-stage.md) | 40 dk |
| 2 · Docker Compose | [Dört servisi tek komutla ayağa kaldırma](LAB-2-compose.md) | 40 dk |
| 3 · Registry ve image sürüm stratejisi | [Etiketleme, değişmezlik ve retention](LAB-3-registry-stratejisi.md) | 35 dk |
| 4 · Image güvenliği ve mimari | [Tarama, raporlama ve karşılaştırma](LAB-4-image-guvenligi.md) | 35 dk |

Toplam lab süresi: 150 dk.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 10:00 | Modül 1 anlatım |
| 10:00 - 10:40 | Lab 1 |
| 10:40 - 10:55 | Ara |
| 10:55 - 11:40 | Modül 2 anlatım |
| 11:40 - 12:20 | Lab 2 |
| 12:20 - 13:15 | Öğle |
| 13:15 - 14:00 | Modül 3 anlatım |
| 14:00 - 14:35 | Lab 3 |
| 14:35 - 14:50 | Ara |
| 14:50 - 15:35 | Modül 4 anlatım |
| 15:35 - 16:10 | Lab 4 |
| 16:10 - 16:20 | Kapanış, `dogrula.sh` |

## Başlamadan önce

Gün 2'yi tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-03/gun-03-baslangic.sh
```

Depo Gün 2 sonundaki hale gelir: `api/Dockerfile` ve `api/.dockerignore` dolu.

## Gün sonunda

```bash
~/lab/lablar/gun-03/dogrula.sh
```

## Bu gün ölçüm günüdür

Üç labda da sayı kaydedeceksiniz. `~/lab/lablar/gun-02/olcum-tablosu.md`
dosyasını yanınızda tutun; v3 sütununu bugün dolduracaksınız.

**Uyarı:** CVE veri tabanı her gün güncellenir. Dokümandaki bulgu sayıları
referanstır, sizinkiler farklı çıkacaktır. Önemli olan öncesi/sonrası oranıdır.
