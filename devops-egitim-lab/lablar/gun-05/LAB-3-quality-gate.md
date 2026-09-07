# Gün 5 · Modül 3 — Quality Gate ve pipeline'ı kırma
## Lab: Kapının bağlanması, ihlalin build'i kırması ve düzeltilmesi

**Süre:** 40 dk · **Ön koşul:** Lab 2

### Modülden hatırlayın

- **Clean as You Code:** kurallar tüm kod tabanına değil, yalnızca **yeni
  yazılan koda** uygulanır. Mevcut projelerde uygulanabilir tek stratejidir.
- "Yeni kod" tanımı seçilebilir: önceki sürümden bu yana, son N gün,
  ya da bir referans dala göre fark.
- Eşikler yeni kod üzerinde belirlenir: coverage, duplication, security rating,
  reliability rating.
- Quality profile, kural setini kuruma göre özelleştirir. Gate eşikleri
  belirler, profile hangi kuralların çalışacağını belirler.

### Ne yapacaksınız

Şu ana kadar SonarQube sadece rapor üretiyordu. Bu labda kapıyı devreye alacak
ve **hazır bir değişiklikle kapıyı kıracaksınız**. Sonra kapının doğru
ayarlanıp ayarlanmadığını tartışacaksınız.

### Başlamadan önce

```bash
curl -fsS -u "admin:<SONAR_SIFRE>" \
  http://sonar.egitim.local:9000/api/qualitygates/list \
  | python3 -c "import sys,json;print([g['name'] for g in json.load(sys.stdin)['qualitygates']])"
```

`Ctech Gate` listede olmalı.

### Adımlar

#### 1. Kapının koşullarını inceleyin (5 dk)

SonarQube'da **Quality Gates > Ctech Gate**.

| Koşul | Eşik | Ne demek |
|---|---|---|
| Coverage on New Code | < 60% başarısız | Yeni kodun en az yüzde 60'ı test edilmeli |
| Duplicated Lines on New Code | > 3% başarısız | Yeni kodda kopyala-yapıştır sınırlı |
| New Violations | > 0 başarısız | Yeni kodda hiçbir kural ihlali olmamalı |
| Security Rating on New Code | A değilse başarısız | Yeni kodda güvenlik açığı yok |
| Reliability Rating on New Code | A değilse başarısız | Yeni kodda hata riski yok |

Hepsi **yeni kod** üzerinde. Mevcut kod tabanındaki yüzlerce bulgu pipeline'ı
kırmaz; yeni eklediğiniz tek bir bulgu kırar.

Bu tercih bilinçlidir. "Önce tüm eski borcu ödeyelim" yaklaşımı hiçbir zaman
başlamaz; "bugünden sonra yeni borç yok" yaklaşımı ilk gün uygulanabilir.

**Project Settings > Quality Gate** bölümünde `Ctech Gate` seçili olmalı.

**Project Settings > New Code** bölümünü açın. Yeni kod tanımı ne?
Bu ayarı değiştirirseniz kapının değerlendirdiği kod kümesi değişir.

#### 2. Pipeline'da kapıyı bekleyin (5 dk)

`.gitlab-ci.yml` içinde `kalite:sonarqube` job'unda iki satırı değiştirin:

```yaml
      -Dsonar.qualitygate.wait=true
      -Dsonar.qualitygate.timeout=300
```

Build job'larını kaliteden sonraya alın:

```yaml
build:api:
  stage: build
  needs:
    - kalite:sonarqube
```

Aynısını `build:web` için de yapın.

```bash
git add .gitlab-ci.yml
git commit -m "ci: quality gate bekleniyor"
git push
```

Pipeline yeşil olmalı: mevcut kodda **yeni** bulgu yok.

#### 3. Kapıyı kıran değişikliği uygulayın (7 dk)

Hazır bir değişiklik var. Yeni bir uç nokta ekliyor; kodu okumadan uygulayın.

```bash
cd ~/ctech-store
git checkout -b ozellik/kampanya
~/lab/senaryolar/kalite-kapisi/uygula.sh --repo ~/ctech-store
```

Çıktı:

```
eklendi: api/src/routes/kampanya.js
guncellendi: api/src/app.js
```

```bash
git add -A
git commit -m "feat(kampanya): kampanya uc noktasi eklendi"
git push -u origin ozellik/kampanya
```

#### 4. Kapının kırıldığını görün (8 dk)

Pipeline'ı izleyin. `kalite:sonarqube` job'u kırmızı olmalı:

```
QUALITY GATE STATUS: FAILED - View details on http://sonar.egitim.local:9000/dashboard?id=...
ERROR: Job failed: exit code 1
```

`build:api` ve `build:web` **çalışmadı**. Kapıyı geçmeyen kod imaj hâline gelmiyor.

SonarQube'da projenizde **New Code** sekmesine geçin. Hangi koşulların
düştüğünü görün.

Beklenen bulgular:

| Koşul | Neden düştü |
|---|---|
| Coverage on New Code | `kampanya.js` için hiç test yok, yeni kod coverage'ı 0 |
| Security Rating | Sabit kodlanmış kimlik bilgisi ve SQL injection |
| New Violations | Kullanılmayan değişken, `==` kullanımı, tekrar eden metin |
| Duplicated Lines | Doğrulama bloğu üçüncü kez kopyalanmış |

**Issues** sekmesinde her bulguyu açın. Dosyanın hangi satırında?

#### 5. Merge request üzerinde görünürlüğü kontrol edin (5 dk)

Tarayıcıda merge request açın (`ozellik/kampanya` → `main`).

Merge request sayfasında görmeniz gerekenler:

- Pipeline durumu kırmızı
- `Merge` düğmesi devre dışı (eğer "Pipelines must succeed" ayarı açıksa)
- Test raporu ve coverage bilgisi

Bulgular geliştiriciye **kod incelemesi sırasında** görünmeli; ayrı bir
araca gitmesi gerekmemeli. SonarQube'un GitLab entegrasyonu bunu sağlar.

#### 6. Tartışın ve geri alın (10 dk)

Kodu düzeltmeyin. Bunun yerine tartışın:

1. Bu değişikliği üretime gönderen bir ekip hangi sorunları yaşardı?
2. Kapı olmasaydı bu bulgular ne zaman fark edilirdi?
3. Kapıyı geçmek için geliştirici ne yapmalı? (Testleri yazmak, sabit
   kodlanmış anahtarı ortam değişkenine taşımak, sorguyu parametrelemek.)
4. Kapı çok sıkı olsaydı ekip ne yapardı? "Gate'i geçici olarak kapatalım"
   baskısıyla nasıl başa çıkarsınız?

Geri alın:

```bash
~/lab/senaryolar/kalite-kapisi/uygula.sh --repo ~/ctech-store --geri-al
git add -A
git commit -m "revert: kampanya uc noktasi geri alindi"
git push
git checkout main
```

Merge request'i **açmayın**; bu dal birleşmeyecek.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-05/dogrula.sh 3
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Kapı hep yeşil kalıyor | Kapı projeye bağlı değil | Project Settings > Quality Gate |
| `qualitygate.wait` etkisiz | Yazım hatası | Parametre tam olarak `-Dsonar.qualitygate.wait=true` |
| "timed out waiting for quality gate" | Analiz kuyrukta bekliyor | `timeout=300` değerini artırın |
| Yeni kod bulunamadı | Sığ klon ya da New Code tanımı | `GIT_DEPTH: "0"` ve New Code ayarını kontrol edin |
| `uygula.sh` "ctech-store deposu degil" | Yanlış `--repo` yolu | Yol `~/ctech-store` olmalı |
| Kapı kırıldı ama build çalıştı | `needs` eksik | build job'larına `needs: [kalite:sonarqube]` |

### Bitirdiyseniz

- Kapıya `Security Hotspots Reviewed` koşulu ekleyip etkisini görün.
- Coverage eşiğini yüzde 80'e çıkarın ve normal bir değişiklikte bile kapının
  nasıl kırıldığını gözleyin. Çok sıkı bir kapı hangi davranışı teşvik eder?
- **Quality Profiles** bölümünde `Sonar way` profilini kopyalayıp bir kuralı
  devre dışı bırakın. Kural setini kuruma göre özelleştirmenin riski ne?
- `sonar.qualitygate.wait` yerine kapı sonucunu API'den okuyan bir job yazın:
  ```bash
  curl -u "$SONAR_TOKEN:" "$SONAR_HOST_URL/api/qualitygates/project_status?projectKey=$CI_PROJECT_PATH_SLUG"
  ```
  Hangisi daha esnek?
