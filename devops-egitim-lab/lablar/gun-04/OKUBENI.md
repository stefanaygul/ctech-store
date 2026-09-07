# Gün 4 — CI/CD ve İlk Pipeline

**Müfredat amacı:** Elle yapılan build, test ve publish adımlarını otomatik
bir pipeline'a taşımak.

**Gün sonu çıktısı:** Push ile tetiklenen, image üreten ve registry'ye
publish eden çalışan bir pipeline.

| Modül | Lab | Süre |
|---|---|---|
| 1 · CI/CD kavramları ve pipeline anatomisi | [Elle yapılanı ölçün, pipeline'ı planlayın](LAB-1-elle-olcum-ve-plan.md) | 30 dk |
| 2 · Runner mimarisi ve pipeline-as-code | [Runner kurulumu ve ilk pipeline](LAB-2-runner-ilk-pipeline.md) | 40 dk |
| 3 · Gerçek bir pipeline'ın kurulması | [Uçtan uca CI pipeline](LAB-3-tam-pipeline.md) | 45 dk |
| 4 · Pipeline sorun giderme | [Dört bozuk pipeline üzerinde teşhis](LAB-4-bozuk-pipeline.md) | 45 dk |

Toplam lab süresi: 160 dk.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 10:00 | Modül 1 anlatım |
| 10:00 - 10:30 | Lab 1 |
| 10:30 - 10:45 | Ara |
| 10:45 - 11:25 | Modül 2 anlatım |
| 11:25 - 12:05 | Lab 2 |
| 12:05 - 13:00 | Öğle |
| 13:00 - 13:40 | Modül 3 anlatım |
| 13:40 - 14:25 | Lab 3 |
| 14:25 - 14:40 | Ara |
| 14:40 - 15:15 | Modül 4 anlatım |
| 15:15 - 16:00 | Lab 4 |
| 16:00 - 16:10 | Kapanış, `dogrula.sh` |

## Bugünün riski

**Runner kaydı bu eğitimin en çok takılınan adımıdır.** Sınıfın üçte biri
burada zorlanır. Kayıt komutunu Lab 2'de tam haliyle veriyoruz; katılımcılara
elle yazdırmayın, kopyalatın.

`--docker-network-mode ctech-lab` parametresi bugün gereksiz görünür ama
Gün 6'da lazım olur. Eksikse sorun iki gün sonra ortaya çıkar.

## Başlamadan önce

Gün 3'ü tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-04/gun-04-baslangic.sh
```

## Gün sonunda

```bash
~/lab/lablar/gun-04/dogrula.sh
```

Gün 4'ten itibaren doğrulama betiği GitLab API'sini kullanır. Lab 2'nin
son adımında oluşturacağınız token dosyası bunun içindir.
