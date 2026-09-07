# Gün 5 · Modül 4 — Kalite yönetişimi ve artifact akışı
## Lab: Package registry'ye publish ve build promotion

**Süre:** 35 dk · **Ön koşul:** Lab 3

### Modülden hatırlayın

- Eşikler ekiple birlikte belirlenir. Tek taraflı konan kapı ilk baskıda kapatılır.
- Kademeli benimseme: önce **raporla**, sonra **uyar**, sonra **blokla**.
  Doğrudan bloklamaya geçen ekipler kapıyı devre dışı bırakır.
- Technical debt görünür kılınmalı ve planlamaya dahil edilmelidir;
  "bir gün hallederiz" bir plan değildir.
- **Build promotion:** aynı artifact dev, test ve üretim ortamları boyunca
  **yeniden build edilmeden** ilerler. Yeniden build edilen artifact,
  test edilmiş artifact değildir.
- İzlenebilirlik: image metadata'sında commit SHA, pipeline kimliği ve
  build zamanı taşınır.

### Ne yapacaksınız

Yayın paketini üretip GitLab package registry'ye yükleyeceksiniz. Sonra
build promotion'ı **kanıtlayarak** uygulayacaksınız: aynı digest'in
ortamlar arasında değişmediğini göstereceksiniz.

Bugün ürettiğiniz paketi yarın Ansible ile sunucuya kuracaksınız.

### Başlamadan önce

```bash
cd ~/ctech-store && git pull
docker images "*/api" --format '{{.Repository}}:{{.Tag}}' | head -5
```

### Adımlar

#### 1. Yayın paketini yerelde üretin (7 dk)

Uygulamayı ve üretim bağımlılıklarını tek arşivde toplayın. Hedef sunucunun
internete çıkması gerekmesin.

```bash
cd ~/ctech-store/api
rm -rf /tmp/paket && mkdir -p /tmp/paket
cp -r package.json package-lock.json src /tmp/paket/
cd /tmp/paket && npm ci --omit=dev --no-audit --no-fund
tar czf /tmp/ctech-api.tar.gz package.json src node_modules
ls -lh /tmp/ctech-api.tar.gz
sha256sum /tmp/ctech-api.tar.gz
```

Örnek çıktı:

```
-rw-r--r-- 1 katilimci01 katilimci01 2.8M ... /tmp/ctech-api.tar.gz
f52d6a61a8172b2665bc18c59def5c07...  /tmp/ctech-api.tar.gz
```

#### 2. Reproducible build'i deneyin (5 dk)

Aynı girdiden aynı çıktı gelir mi? Kanıtlayın.

```bash
cd /tmp/paket
tar czf /tmp/a1.tar.gz package.json src
sleep 1
tar czf /tmp/a2.tar.gz package.json src
sha256sum /tmp/a1.tar.gz /tmp/a2.tar.gz
```

Şimdi sabit parametrelerle:

```bash
tar --sort=name --mtime='UTC 2020-01-01' --owner=0 --group=0 --numeric-owner \
    -czf /tmp/r1.tar.gz package.json src
sleep 1
tar --sort=name --mtime='UTC 2020-01-01' --owner=0 --group=0 --numeric-owner \
    -czf /tmp/r2.tar.gz package.json src
sha256sum /tmp/r1.tar.gz /tmp/r2.tar.gz
```

İki digest aynı olmalı.

Çalışma kâğıdına yazın: hangi durumda digest'ler farklı çıktı, sebebi ne?

> Not: tar uygulamasına göre sonuç değişebilir. GNU tar ile sabit
> parametreler kullanmak, sonucu implementasyondan bağımsız hâle getirir.

Reproducible build neden önemli: aynı commit'ten iki kez build alırsanız
aynı artifact'i almalısınız. Aksi halde "üretimde çalışan şey neydi"
sorusunun cevabı yoktur.

#### 3. Paketleme job'unu pipeline'a ekleyin (8 dk)

`.gitlab-ci.yml` içinde `stages` listesine `paketle` ekleyin (build'den sonra):

```yaml
paketle:yayin:
  stage: paketle
  image: node:20-alpine
  needs:
    - kalite:sonarqube
  script:
    - apk add --no-cache tar curl
    - cd api
    - npm ci --omit=dev
    - tar --sort=name --mtime='UTC 2020-01-01' --owner=0 --group=0 --numeric-owner
        -czf "$CI_PROJECT_DIR/ctech-api.tar.gz" package.json src node_modules
    - cd "$CI_PROJECT_DIR"
    - echo "Paket boyutu:" && du -h ctech-api.tar.gz
    - echo "Paket digest:" && sha256sum ctech-api.tar.gz
  artifacts:
    paths:
      - ctech-api.tar.gz
    expire_in: 1 week
```

#### 4. Package registry'ye yükleyin (7 dk)

Artifact geçicidir (`expire_in`). Kalıcı olarak saklanacak sürümler
package registry'ye gider.

Aynı job'un sonuna ekleyin:

```yaml
    - |
      SURUM=$(node -p "require('./api/package.json').version")
      curl --fail --silent --show-error \
        --header "JOB-TOKEN: $CI_JOB_TOKEN" \
        --upload-file ctech-api.tar.gz \
        "${CI_API_V4_URL}/projects/${CI_PROJECT_ID}/packages/generic/ctech-api/${SURUM}-${CI_COMMIT_SHORT_SHA}/ctech-api.tar.gz"
      echo "Yuklendi: ctech-api ${SURUM}-${CI_COMMIT_SHORT_SHA}"
```

`$CI_JOB_TOKEN` her job için otomatik üretilir; ayrı bir token tanımlamazsınız.

Sürüm adında hem semantik sürüm hem commit SHA var. **Snapshot ile release
ayrımı** budur: `2.0.0-a1b2c3d` bir snapshot, `2.0.0` bir release'dir.

```bash
cd ~/ctech-store
git add .gitlab-ci.yml
git commit -m "ci: yayin paketi ve package registry"
git push
```

Tarayıcıda **Deploy > Package Registry** bölümünde paketi görün.

#### 5. Build promotion'ı kanıtlayın (8 dk)

Şimdi asıl konu: **aynı artifact yeniden build edilmeden ilerlemeli.**

Yanlış yaklaşım (yeniden build):

```yaml
build:uretim:
  script:
    - docker build -t "$IMAJ:uretim" api      # YANLIS: yeniden build
```

Doğru yaklaşım (yalnızca yeni etiket):

```yaml
yayinla:uretim:
  stage: yayinla
  image: docker:27-cli
  needs: [build:api]
  rules:
    - if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'
      when: manual
  script:
    - echo "$CI_REGISTRY_PASSWORD" | docker login -u "$CI_REGISTRY_USER" --password-stdin "$CI_REGISTRY"
    - docker pull "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
    - docker tag "$IMAJ_API:$CI_COMMIT_SHORT_SHA" "$IMAJ_API:uretim"
    - docker push "$IMAJ_API:uretim"
```

Kanıtlayın: iki etiketin digest'i aynı olmalı.

```bash
IMAJ=registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/api
SHA=$(git rev-parse --short HEAD)
docker pull -q "$IMAJ:$SHA"
docker tag "$IMAJ:$SHA" "$IMAJ:uretim"
docker push -q "$IMAJ:uretim"

docker inspect "$IMAJ:$SHA"    --format '{{index .RepoDigests 0}}'
docker inspect "$IMAJ:uretim"  --format '{{index .RepoDigests 0}}'
```

İki digest aynı olmalı. Aynıysa üretime giden şey, test edilen şeydir.

Çalışma kâğıdına yazın: yeniden build etseydik hangi risk doğardı?

#### 6. Kademeli benimseme planı yazın (5 dk)

Kapıyı bugün sıkı ayarladık. Gerçek bir ekipte bu bir günde olmaz.

`KALITE-PLANI.md` dosyası oluşturun:

```markdown
# Kalite kapısı benimseme planı

## Aşama 1 — Raporla (hafta 1-2)
- Kapı çalışır, sonucu gösterir, build'i kırmaz
- `allow_failure: true`
- Amaç: ekibin sayıyı görmesi

## Aşama 2 — Uyar (hafta 3-4)
- Merge request'te yorum olarak görünür
- Hâlâ bloklamaz
- Amaç: alışkanlık oluşması

## Aşama 3 — Blokla (hafta 5+)
- Kapı kırmızıysa merge edilemez
- Amaç: yeni borç birikmemesi

## Eşikler
| Metrik | Başlangıç | Hedef | Ne zaman |
|---|---|---|---|
| Coverage on New Code | | | |
| New Violations | | | |

## "Gate'i geçici kapatalım" baskısına yanıt
[Ekipçe yazın]

## Technical debt
| Bulgu | Tahmini iş | Hangi sprint |
|---|---|---|
```

```bash
git add KALITE-PLANI.md
git commit -m "docs: kalite kapisi benimseme plani"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-05/dogrula.sh
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `curl` upload 401 dönüyor | `JOB-TOKEN` başlığı yanlış yazılmış | Başlık adı tam olarak `JOB-TOKEN` |
| Upload 404 dönüyor | `CI_API_V4_URL` ya da proje kimliği yanlış | Değişkenleri `echo` ile yazdırın |
| Package Registry boş | Job çalışmadı ya da hata verdi | Job log'unu okuyun |
| `tar: unrecognized option --sort` | BSD tar kullanılıyor | Job içinde GNU tar var; yerelde farklı olabilir |
| İki digest farklı | Etiketlemek yerine yeniden build edilmiş | `docker build` yerine `docker tag` kullanın |
| `du -h` paket 50 MB üzerinde | `--omit=dev` unutuldu | Bayrağı ekleyin |

### Bitirdiyseniz

- Package registry'den paketi indirip digest'ini yerel paketle karşılaştırın.
- `docker buildx imagetools inspect` ile iki etiketin aynı manifeste işaret
  ettiğini registry üzerinden doğrulayın.
- SonarQube'da **Activity** grafiğine bakın. Bu hafta technical debt arttı mı azaldı mı?
- `KALITE-PLANI.md` içindeki eşikleri gerçek bir ekip için doldurun.
  Coverage eşiğini yüzde kaçtan başlatırdınız ve neden?
