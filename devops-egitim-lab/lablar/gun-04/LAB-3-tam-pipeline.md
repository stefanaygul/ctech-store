# Gün 4 · Modül 3 — Gerçek bir pipeline'ın kurulması
## Lab: Uçtan uca CI pipeline yazımı ve push ile tetiklenmesi

**Süre:** 45 dk · **Ön koşul:** Lab 2

### Modülden hatırlayın

- Container içinden image build etmenin üç yolu var:

| Yaklaşım | Nasıl çalışır | Güvenlik |
|---|---|---|
| Docker-in-Docker | Job içinde ayrı bir daemon | `--privileged` ister, en riskli |
| Socket mount | Host daemon'ı paylaşılır | Job host'un tamamına erişir |
| Kaniko / Buildah | Daemon'sız, kullanıcı alanında build | Root gerektirmez, en güvenli |

  Bu eğitimde socket mount kullanıyoruz: kurulumu basit, riski bilinçli kabul edilmiş.

- Aşamalar arası veri iki şekilde taşınır: **artifact** (her job'da yüklenip
  indirilir) ve **cache** (değişmedikçe korunur).
- `needs` bir job'ı stage sırasından çıkarır ve bağımlılık grafiği kurar.
  Paralellik buradan gelir.

### Ne yapacaksınız

Lab 1'de yazdığınız planı gerçek bir pipeline'a çevireceksiniz.
Dört aşama: bağımlılıkları kur, testleri koştur, imajı build et, registry'ye it.

Bugün ürettiğiniz imajları Gün 7'de Kubernetes'e dağıtacaksınız.

### Başlamadan önce

```bash
cd ~/ctech-store
git pull
cat PIPELINE-PLANI.md | head -20
docker login registry.egitim.local:5050 -u <KATILIMCI>
```

### Adımlar

#### 1. Aşamaları tanımlayın (5 dk)

`.gitlab-ci.yml` dosyasını baştan yazın. İlk blok:

```yaml
stages:
  - kur
  - test
  - build
  - yayinla

variables:
  IMAJ_API: "$CI_REGISTRY_IMAGE/api"
  IMAJ_WEB: "$CI_REGISTRY_IMAGE/web"
  DOCKER_HOST: "unix:///var/run/docker.sock"

default:
  interruptible: true
```

`$CI_REGISTRY_IMAGE` değişkenini GitLab üretir; adres yazmazsınız.
Bunu elle yazmak Lab 4'ün 4. vakasının sebebidir.

#### 2. Kurulum job'unu yazın (5 dk)

```yaml
kur:bagimliliklar:
  stage: kur
  image: node:20-alpine
  script:
    - cd api
    - npm ci
    - echo "Kurulan paket sayisi:"
    - ls node_modules | wc -l
  artifacts:
    paths:
      - api/node_modules/
    expire_in: 1 hour
```

**Artifact yolları depo köküne göredir.** `script` içindeki `cd api`
artifact yolunu etkilemez. Bu, Lab 4'ün 2. vakasının sebebidir.

#### 3. Test job'unu yazın (5 dk)

```yaml
test:birim:
  stage: test
  image: node:20-alpine
  needs:
    - kur:bagimliliklar
  script:
    - cd api
    - npm run test:ci
  artifacts:
    when: always
    expire_in: 1 week
    paths:
      - api/coverage/
      - api/reports/
    reports:
      junit: api/reports/junit.xml
```

`when: always` önemlidir: test başarısız olsa da rapor yüklensin.

#### 4. Build job'larını yazın (10 dk)

```yaml
build:api:
  stage: build
  image: docker:27-cli
  needs: []
  script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
    - docker build
      --tag "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
      --tag "$IMAJ_API:$CI_COMMIT_REF_SLUG"
      api
    - docker push "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
    - docker push "$IMAJ_API:$CI_COMMIT_REF_SLUG"
    - echo "Imaj boyutu:"
    - docker image inspect "$IMAJ_API:$CI_COMMIT_SHORT_SHA" --format '{{.Size}}'
```

Aynısını `build:web` için `web` dizini ve `$IMAJ_WEB` ile yazın.

Üç noktaya dikkat edin:

- `$CI_REGISTRY_USER` ve `$CI_REGISTRY_PASSWORD` GitLab tarafından üretilir;
  her job için geçici bir kimliktir.
- `needs: []` job'u stage sırasından çıkarır; testle **eş zamanlı** başlar.
- `docker build` birden fazla satıra yayılmış. YAML bunu tek satır yapar.
  Ters bölü (`\`) koymayın; YAML'de gereksizdir ve hataya yol açar.

Gün 3 Modül 3'te öğrendiğiniz etiketleme stratejisi burada uygulanıyor:
commit SHA (değişmez) ve dal adı (değişken).

#### 5. Yayınlama job'unu yazın (5 dk)

```yaml
yayinla:surum-etiketi:
  stage: yayinla
  image: docker:27-cli
  needs:
    - build:api
    - build:web
  rules:
    - if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'
  script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
    - docker pull "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
    - docker tag "$IMAJ_API:$CI_COMMIT_SHORT_SHA" "$IMAJ_API:latest"
    - docker push "$IMAJ_API:latest"
```

`rules` sayesinde bu job yalnızca ana dalda çalışır.

#### 6. İtin ve izleyin (5 dk)

```bash
git add .gitlab-ci.yml
git commit -m "ci: uctan uca pipeline"
git push
```

**Build > Pipelines** sayfasında dört aşamayı görün.

`test:birim` job'unun log'unda gerçek çıktı:

```
> jest --runInBand --ci --coverage --reporters=default --reporters=jest-junit

PASS test/pricing.test.js
PASS test/health.test.js
PASS test/validation.test.js
-----------------|---------|----------|---------|---------|
File             | % Stmts | % Branch | % Funcs | % Lines |
-----------------|---------|----------|---------|---------|
All files        |   38.27 |    28.29 |   35.71 |   39.27 |
...
Test Suites: 3 passed, 3 total
Tests:       15 passed, 15 total
```

Coverage yüzde 39. Düşük ve bilerek böyle bırakıldı; Gün 5'te ne yapacağımızı
konuşacağız.

**Tests** sekmesini açın: 15 testin listesi süreleriyle görünmeli.
Bu `reports: junit:` satırı sayesinde çalışır.

#### 7. Registry'de doğrulayın (5 dk)

Tarayıcıda **Deploy > Container Registry**. `api` ve `web` depolarını görün.

```bash
docker pull registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/api:latest
docker run --rm registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/api:latest node --version
```

#### 8. Pipeline süresini ölçün ve iyileştirin (5 dk)

Pipeline sayfasında toplam süreyi not edin. Lab 1'de ölçtüğünüz elle
yapma süresiyle karşılaştırın.

Şimdi artifact yerine cache kullanın:

```yaml
kur:bagimliliklar:
  stage: kur
  image: node:20-alpine
  cache:
    key:
      files:
        - api/package-lock.json
    paths:
      - api/node_modules/
  script:
    - cd api
    - npm ci
```

`test:birim` job'una aynı `cache` bloğunu ekleyin ve `needs` satırını silin.

İtin, süreyi tekrar ölçün ve farkı not edin. Artifact her job'da yüklenip
indirilir; cache yalnızca `package-lock.json` değişince yenilenir.

> **Not:** Lab 4'ün 2. vakası artifact yapısını kullanır. Vakayı çalıştıran
> betik gerekli değişikliği kendisi yapar.

```bash
git add .gitlab-ci.yml
git commit -m "ci: bagimliliklar cache ile tasiniyor"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-04/dogrula.sh 3
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `docker: not found` | Job image'i `docker:27-cli` değil | build job'larının `image:` satırını kontrol edin |
| `docker login` "unauthorized" | Elle değer yazılmış | `$CI_REGISTRY_*` değişkenlerini kullanın |
| `denied: requested access ... denied` | İmaj yolu proje yolundan farklı | `$CI_REGISTRY_IMAGE` kullanın |
| `jest: not found` | node_modules gelmedi | `needs` ya da `cache` yapılandırmasını kontrol edin |
| Tests sekmesi boş | junit raporu üretilmedi | `api/reports/junit.xml` yolunu kontrol edin |
| `yayinla` özellik dalında çalışıyor | `rules` satırı eksik | `if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'` |
| Build "no space left on device" | Runner diski dolu | `docker system prune -af`; Lab 4 vaka 4'te göreceğiz |

### Bitirdiyseniz

- `build:api` job'una `--cache-from` ekleyip build süresini ölçün.
- `test:birim` job'una `coverage: '/All files\s*\|\s*([\d.]+)/'` ekleyin.
  Pipeline sayfasında coverage rozeti görünecek.
- `rules:changes` ile `web/` değişmediğinde `build:web` job'unu atlayın.
  Pipeline süresi ne kadar düştü?
- Kaniko ile aynı build'i deneyin ve socket mount ile karşılaştırın:
  ```yaml
  image:
    name: gcr.io/kaniko-project/executor:debug
    entrypoint: [""]
  ```
  Hangi durumda hangisini seçerdiniz?
