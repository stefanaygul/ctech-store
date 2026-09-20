# Kademeli benimseme: gate'i once bilgilendirici, sonra zorunlu yapmak

Bu ornek: mevcut bir projeye quality gate eklerken ekibi bir gunde kirmiziya
bogmadan, uc asamada kapiyi kapatmak. Iki platform icin de.

Yanlis yol: ilk gun `wait=true` + `abortPipeline: true`. Yuzlerce eski bulgu
var, her pipeline kirmizi, ekip gate'i kapatir ve bir daha acmaz.

Dogru yol: gate yalnizca **yeni kod**a bakar (SonarQube'un varsayilani zaten
bu), ama pipeline'i durdurma yetkisi asamali verilir.

## Asama 1 - Gorunur, durdurmaz (ilk 2 hafta)

Analiz kosar, sonuc loga ve arayuze yazilir, pipeline yesil kalir.

GitLab:

```yaml
sonar-analiz:
  stage: analiz
  image: node:22-slim
  script:
    - npm install -g @sonar/scan
    # wait=true var: sonuc loga yazilir ve job kirmizi doner...
    - sonar-scanner-npm -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
  # ...ama allow_failure pipeline'i gecirir. Job sari: gorunur, durdurmaz.
  allow_failure: true
```

Jenkins:

```groovy
stage('gate') {
  steps {
    timeout(time: 5, unit: 'MINUTES') {
      // false: gate sonucu loga yazilir, build devam eder.
      waitForQualityGate abortPipeline: false
    }
  }
}
```

Bu asamada ekibin isi: SonarQube'daki "yeni kod" bulgularini gorup
kapatmayi ogrenmek. Eski bulgulara dokunulmaz.

## Asama 2 - Yeni kodda zorunlu (2-6. hafta)

`allow_failure` kaldirilir / `abortPipeline: true` yapilir. Gate hala
yalnizca yeni koda bakiyor; eski borc kirmizi yapmiyor.

GitLab: `allow_failure: true` satirini silin. Jenkins: `abortPipeline: true`.

Bu andan itibaren: yeni kod testsiz giremez, yeni kod yeni bulgu tasiyamaz.
Eski kod dokunuldugu olcude temizlenir ("boy scout" kurali gate'e donusmus
olur).

## Asama 3 - Esikleri sikilastirma (6. haftadan sonra)

Gate kosullari proje bazinda yukseltilir: yeni kod coverage %80 -> %90,
duplication %3 -> %1. Bu SonarQube arayuzunde yapilir, pipeline dosyasi
degismez (Quality Gates > Sonar way > Copy; kosullari kopyada degistirin, projeye atayin).

## Ne zaman ilerlenir

Bir asamadan digerine gecmenin olcusu takvim degil, davranis: son iki haftada
gate'in sari dondugu pipeline sayisi sifira yaklastiysa ekip hazirdir.
Yaklasmadiysa ya esik yanlis ya da yeni kod tanimi yanlis - once ona bakin.

## Semgrep icin ayni desen

```yaml
semgrep:
  script:
    - semgrep --config .semgrep/kurumsal-kurallar.yml --metrics=off --error src
  allow_failure: true      # asama 1; asama 2'de silinir
```

Semgrep'te "yeni kod" kavrami olmadigi icin asama 2'ye gecmeden once mevcut
bulgularin sifirlanmasi ya da `# nosemgrep` ile gerekceli olarak
susturulmasi gerekir. Kural bazinda ilerlemek daha kolaydir: once
`console.log` yasagi zorunlu olur, bir hafta sonra loglama kurali, sonra
SQL kurali.
