# Gün 9 — Continuous Delivery, GitOps ve DevSecOps

**Müfredat amacı:** Dağıtımı bir insan işi olmaktan çıkarıp, güvenlik
kontrolleri gömülü ve kendini düzelten bir sürece dönüştürmek.

**Gün sonu çıktısı:** Güvenlik kontrolleri gömülü, GitOps ile yönetilen ve
otomatik deploy eden bir teslimat hattı.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Deployment stratejileri ve pipeline'dan deploy | [Rolling update, rollback, blue/green, canary](LAB-1-deployment-stratejileri.md) | 45 dk |
| 2 · GitOps | [Argo CD, konfigürasyon reposu, drift](LAB-2-gitops.md) | 45 dk |
| 3 · DevSecOps kavramlar ve güvenli yaşam döngüsü | [Katman haritası ve bulgu politikası](LAB-3-devsecops-katmanlari.md) | 25 dk |
| 4 · Güvenlik kontrollerinin pipeline'a eklenmesi | [Secret, bağımlılık, imaj, IaC, DAST](LAB-4-guvenlik-kontrolleri.md) | 45 dk |

Toplam lab süresi: 160 dk.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 09:55 | Modül 1 anlatım |
| 09:55 - 10:40 | Lab 1 |
| 10:40 - 10:55 | Ara |
| 10:55 - 11:35 | Modül 2 anlatım |
| 11:35 - 12:20 | Lab 2 |
| 12:20 - 13:10 | Öğle |
| 13:10 - 13:45 | Modül 3 anlatım |
| 13:45 - 14:10 | Lab 3 |
| 14:10 - 14:25 | Ara |
| 14:25 - 15:05 | Modül 4 anlatım |
| 15:05 - 15:50 | Lab 4 |
| 15:50 - 16:15 | Kapanış, `dogrula.sh` |

## Bugünün riski

**Argo CD kurulumu.** `kubectl apply` ile kurmak `metadata.annotations:
Too long` hatası verir; `--server-side` şart. Lab metninde yazıyor ama
katılımcı kopyalarken atlayabilir.

**Modül 3'ün "kod yazılmayan lab" olması.** Bazı katılımcılar bunu boş
zaman sanır. Öyle değil: Modül 4'ün bütün gerekçesi burada üretilir.
Modül 4'e geçmeden önce herkesin `GUVENLIK-HARITASI.md` dosyasının
dolduğunu görün.

**Modül 4'te pipeline'ın kırmızı olması.** Bu doğru davranıştır ve
katılımcıyı paniğe sokmamalı. Kapıyı gevşetmek yerine bulguyu düzeltmek
ya da gerekçeli istisnaya almak öğretilen şeydir.

**Sıralama tuzağı:** Modül 1'de mavi/yeşil Deployment'larına `app: api`
label'ı verilirse, Gün 8'de Helm ile kurulan pod'lar da aynı Service'e
düşer ve trafik dağılımı anlaşılmaz olur. Lab metni uyarıyor; kontrol edin.

## Bugün düzelen bulgular

Bu gün, ilk sekiz günde bilerek bırakılan üç açığın kapandığı gündür:

| Bulgu | Nereden geliyor | Hangi katman yakaladı |
|---|---|---|
| `PAYMENT_API_KEY` kodda gömülü | Gün 1'den beri | Secret tarama (gitleaks) |
| `lodash 4.17.20` CVE | Gün 1'den beri | Bağımlılık tarama (Trivy fs) |
| `products/search` SQL injection | Gün 5'ten beri SonarQube bildiriyor | SAST + DAST |

Katılımcıya bunu açıkça söyleyin: bu açıklar sekiz gün boyunca **bilerek**
duruyordu, çünkü bulunması gereken şeyin bulunduğunu görmek, temiz bir kod
tabanında tarama çalıştırmaktan daha öğreticidir.

## Başlamadan önce

Gün 8'i tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-09/gun-09-baslangic.sh
```

## Gün sonunda

```bash
~/lab/lablar/gun-09/dogrula.sh
```

40 kontrolün tamamı geçmeli. GitLab ve Argo CD'nin gerçek depoya
bağlanmasını gerektiren üç kontrol, ortam kurulu değilse başarısız olur.
