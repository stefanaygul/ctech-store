# Gün 5 — Test Entegrasyonu, SonarQube ve Quality Gate

**Müfredat amacı:** Pipeline'ı yalnızca derleme mekanizması olmaktan çıkarıp
gerçek bir kalite kapısına dönüştürmek.

**Gün sonu çıktısı:** Kalite kapısından geçmeyen kodun registry'ye çıkamadığı,
uçtan uca çalışan bir pipeline.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Test stratejisi ve pipeline entegrasyonu | [Testler ve coverage raporu](LAB-1-test-entegrasyonu.md) | 35 dk |
| 2 · SonarQube kurulumu ve kavramlar | [Kurulum ve yapılandırma sorunları](LAB-2-sonarqube.md) | 40 dk |
| 3 · Quality Gate ve pipeline'ı kırma | [Kapıyı bağlayın, kırın, düzeltin](LAB-3-quality-gate.md) | 40 dk |
| 4 · Kalite yönetişimi ve artifact akışı | [Package registry ve build promotion](LAB-4-artifact-akisi.md) | 35 dk |

Toplam lab süresi: 150 dk.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 10:00 | Modül 1 anlatım |
| 10:00 - 10:35 | Lab 1 |
| 10:35 - 10:50 | Ara |
| 10:50 - 11:35 | Modül 2 anlatım |
| 11:35 - 12:15 | Lab 2 |
| 12:15 - 13:10 | Öğle |
| 13:10 - 13:50 | Modül 3 anlatım |
| 13:50 - 14:30 | Lab 3 |
| 14:30 - 14:45 | Ara |
| 14:45 - 15:30 | Modül 4 anlatım |
| 15:30 - 16:05 | Lab 4 |
| 16:05 - 16:15 | Kapanış, `dogrula.sh` |

## Bugünün riski

**SonarQube projectKey uyuşmazlığı** bu günün en sık hatasıdır. Katılımcı
projeyi elle oluşturur; key pipeline'daki `$CI_PROJECT_PATH_SLUG` ile aynı
olmazsa analiz "Project not found" der. Lab 2 adım 2'de bu değeri
yazdırıyoruz; atlamayın.

## Başlamadan önce

Gün 4'ü tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-05/gun-05-baslangic.sh
```

Runner kaydını ve token dosyasını kendiniz yapmış olmalısınız; betik bunları yapmaz.

## Gün sonunda

```bash
~/lab/lablar/gun-05/dogrula.sh
```
