# GitLab CI ve Jenkins: karsilik tablosu

Ayni uygulama, ayni kapi, iki platform. `cozum-tam-pipeline.yml` ile
`Jenkinsfile-adim-3.groovy` yan yana okunarak cikarildi.

## Anahtar kelime karsiliklari

| GitLab CI | Jenkins (Declarative) | Fark |
|---|---|---|
| `.gitlab-ci.yml` (depo kokunde, YAML) | `Jenkinsfile` (depo kokunde, Groovy DSL) | Sozdizimi. Ikisi de "pipeline as code" |
| `stages: [build, test]` | `stages { stage('build') {...} stage('test') {...} }` | Sozdizimi. GitLab'da stage listesi ayri, job'lar stage'e atanir; Jenkins'te stage ve icerik ic ice |
| `job:` (bir stage'de birden fazla) | `stage` icinde `steps`, paralel icin `parallel {}` | **Kavramsal.** GitLab'in birimi job, Jenkins'in birimi stage. GitLab ayni stage'deki job'lari kendiliginden paralel kosar; Jenkins'te paralellik acikca yazilir |
| `image: node:20-alpine` | `agent { docker { image 'node:20-alpine' } }` | Sozdizimi. Bu demoda Jenkins tarafinda `agent any` + image'a gomulu Node kullanildi; docker agent icin Docker Pipeline eklentisi ve socket erisimi gerekir |
| `tags: [docker]` | `agent { label 'docker' }` | Sozdizimi |
| `script: - npm ci` | `steps { sh 'npm ci' }` | Sozdizimi |
| `needs: [build]` | Stage sirasi (ust ustte yazilan sirayla) | **Kavramsal.** GitLab'da DAG job seviyesinde ve isteğe bagli; Jenkins Declarative'de stage'ler yazildigi sirayla kosar |
| `artifacts: paths:` | `archiveArtifacts` / `stash`+`unstash` | **Kavramsal.** GitLab'da artifact job'lar arasi tasima aracidir; Jenkins'te ayni agent'ta workspace zaten paylasilir, tasima gerekmez. Agent degisirse `stash` |
| `artifacts: reports: junit:` | `junit 'raporlar/unit.xml'` | Sozdizimi |
| `coverage:` + `coverage_report:` | `recordCoverage tools: [[parser: 'COBERTURA', ...]]` | Sozdizimi. Ikisi de cobertura okur |
| `cache:` | Yok (workspace kalici) veya eklenti | **Kavramsal.** Jenkins'te workspace build'ler arasi silinmez; cache ihtiyaci baska yerden dogar |
| `variables:` | `environment { }` | Sozdizimi |
| CI degiskeni (Settings > CI/CD > Variables, maskeli) | Credentials (Manage Jenkins > Credentials) + `withCredentials` | **Kavramsal.** GitLab'da secret bir degiskendir; Jenkins'te tipli bir nesnedir (secret text, username/password, sertifika) ve kullanildigi blokta cozulur |
| `SONAR_HOST_URL`, `SONAR_TOKEN` degiskenleri | `withSonarQubeEnv('SonarQube')` + global SonarQube tanimi | **Kavramsal.** GitLab'da baglanti bilgisi job'a degisken olarak verilir; Jenkins'te sunucu global yapilandirmada tanimlanir, Jenkinsfile sadece adini soyler |
| `-Dsonar.qualitygate.wait=true` (scanner bekler, sunucuya sorar) | `waitForQualityGate abortPipeline: true` (Jenkins bekler, SonarQube webhook ile haber verir) | **Kavramsal.** Yon farkli: GitLab'da scanner sunucuyu yoklar, Jenkins'te sunucu Jenkins'e gelir. Jenkins tarafinda webhook tanimi sart |
| `-Dsonar.qualitygate.timeout=300` | `timeout(time: 5, unit: 'MINUTES') { ... }` | Sozdizimi |
| `allow_failure: true` | `catchError(buildResult: 'SUCCESS', stageResult: 'FAILURE') { ... }` veya `waitForQualityGate abortPipeline: false` | Sozdizimi; ikisinde de "sari" kavrami var (Jenkins: UNSTABLE) |
| `when: manual` | `input message: 'Prod'a cikilsin mi?'` | **Kavramsal.** GitLab'da job bekler ve dugme belirir; Jenkins'te pipeline durur ve executor'i tutmaya devam edebilir |
| `environment: name: prod` | Yok (eklentiyle) | **Kavramsal.** GitLab'in environment/deployment kaydi Jenkins'te yerlesik degil |
| `rules: - if: $CI_COMMIT_BRANCH == ...` | `when { branch 'main' }` | Sozdizimi |
| `workflow: rules:` | Multibranch Pipeline job tipi + `when` | **Kavramsal.** GitLab'da pipeline'in olusup olusmayacagi dosyada; Jenkins'te job tipine bagli |
| Runner (GitLab'a baglanir, isi ceker) | Agent (controller'a baglanir; JNLP/SSH) | Benzer model, farkli isimler. Ikisinde de calisan taraf sunucuya baglanir |
| `.gitlab-ci.yml` dogrulama: CI Lint | Replay / "Pipeline Syntax" yardimcisi | Sozdizimi |

## Neresi sadece sozdizimi, neresi kavram

Sozdizimi farklari bir tabloyla kapanir; yukaridakilerin yarisi oyle.

Kavramsal farklar dort baslikta toplanir:

1. **Birim:** GitLab job, Jenkins stage. Paralellik GitLab'da varsayilan,
   Jenkins'te acik.
2. **Durum tasima:** GitLab her job'i bos bir container'da baslatir, arada
   artifact/cache tasir. Jenkins ayni agent'ta workspace'i korur.
3. **Secret ve baglanti:** GitLab'da her sey degisken; Jenkins'te credential
   ve global yapilandirma nesneleri.
4. **Gate beklemesinin yonu:** GitLab'da scanner sunucuya sorar (polling);
   Jenkins'te sunucu Jenkins'e bildirir (webhook). Bu yuzden Jenkins
   kurulumunda SonarQube tarafina webhook eklenir, GitLab kurulumunda
   eklenmez.

## Bu demoda bilerek yapilan sadelestirme

Jenkins tarafinda `agent any` kullanildi ve Node, Jenkins image'ina gomuldu.
Uretimde Docker Pipeline eklentisiyle `agent { docker { image '...' } }`
yazilir; bu, GitLab'daki `image:` satirinin dogrudan karsiligidir. Docker
Desktop uzerinde socket paylasimi ve workspace yolu eslesmesi ek kurulum
istedigi icin demoda kapsam disi birakildi.
