# Karsilastirma tablolari

Iki tablo: SonarQube ile Semgrep, GitLab CI ile Jenkins. Rakamlar ve bulgular
Gun 5 demolarindan (`ci-demo-kalitesiz`, 2026-09-10).

## SonarQube - Semgrep

| | SonarQube (Community) | Semgrep (OSS) |
|---|---|---|
| Ne | Sunucu + veritabani + arayuz; proje gecmisi tutar | Tek komutluk tarayici; cikti terminal veya JSON |
| Kurulum | Docker'da 2 container, ~2 GB bellek, ilk acilis 30 sn | Docker image, kurulum yok |
| Kural yazmak | Arayuzden profil duzenlenir; ozel kural yazmak eklenti gelistirmek demek | YAML'da desen; 7 dakikada yazilip test edildi (Demo 4) |
| Kod kokusu, karmasiklik | Evet. `siparis-durumu.js` karmasiklik 69 (esik 15), CRITICAL | Hayir; metrik hesaplamaz |
| Duplication | Evet. `rapor.js` %12.4 | Hayir |
| Coverage | Evet, lcov okur; gate kosulu olur | Hayir |
| Zayif kriptografi (md5) | Evet, `parola.js:5` CRITICAL | Hazir sette bu ornek icin bulgu yok |
| SQL injection (string birlestirme) | **Hayir.** Taint analizi Developer Edition'da | **Evet**, tek desenle: `$DB.query(<... "..." + $X ...>)` |
| `console.log` yasagi | Varsayilan profilde yok (kural var, kapali) | Evet, `console.$M(...)` |
| `child_process` yasagi | Hayir | Evet, hem hazir sette hem kurumsal kuralda |
| Kurumsal konvansiyon (logger kullanimi, yasak API) | Zor | Asil isi bu |
| Gecmis, trend, "yeni kod" | Evet | Hayir; her kosu bagimsiz |
| Quality gate | Evet, sunucuda tanimli, pipeline bekler | Yok; `--error` bayragi cikis kodunu 1 yapar, o kadar |
| Pipeline suresi (bu projede) | 15-20 sn (cache'li) | 3-5 sn |

Ikisi rakip degil, katman: SonarQube "kod ne durumda" sorusuna cevap verir ve
zaman icinde izler; Semgrep "bizim kurallarimiza uyuyor mu" sorusuna cevap
verir ve bir dakikada yeni kural alir. Demo 5'te ayni repoda ikisinin de
kosmasinin sebebi bu.

## GitLab CI - Jenkins

Ozet; tam tablo `jenkins-demo/gitlab-jenkins-karsilastirma.md` icinde.

| Konu | GitLab CI | Jenkins |
|---|---|---|
| Pipeline dosyasi | `.gitlab-ci.yml` (YAML) | `Jenkinsfile` (Groovy) |
| Birim | job (ayni stage'dekiler paralel) | stage (sirali; paralel acikca) |
| Calisma ortami | `image:` - her job bos container | `agent` - workspace kalici |
| Job'lar arasi dosya | `artifacts` / `cache` | Ayni workspace; agent degisirse `stash` |
| Secret | CI degiskeni (maskeli) | Credential nesnesi + `withCredentials` |
| SonarQube baglantisi | `SONAR_HOST_URL`, `SONAR_TOKEN` degiskenleri | Global yapilandirma + `withSonarQubeEnv('SonarQube')` |
| Gate beklemesi | `-Dsonar.qualitygate.wait=true` (scanner sunucuyu yoklar) | `waitForQualityGate abortPipeline: true` (sunucu webhook ile bildirir) |
| Zaman asimi | `-Dsonar.qualitygate.timeout=300` | `timeout(time: 5, unit: 'MINUTES')` |
| Sari sonuc | `allow_failure: true` | `abortPipeline: false` / `catchError` |
| Manuel onay | `when: manual` | `input` |
| Test raporu | `artifacts: reports: junit:` | `junit '...'` |
| Coverage | `coverage:` regex + `coverage_report:` | `recordCoverage` |
