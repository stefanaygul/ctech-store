# Vaka 2 - Pipeline konfigurasyonu

**Tek cumlelik teshis:** Artifact yolu `node_modules/` yazilmis, oysa dizin depo kokune gore
`api/node_modules/`; bu yuzden test job'i bagimliliklari bulamiyor.

## Sinif

Pipeline konfigurasyonu. Kod dogru, arac surumleri dogru, altyapi saglikli.

## Log'da nereye bakilir

Katilimcilar `sh: jest: not found` satirini gorup "jest kurulu degil" diye
`npm install jest` eklemeye calisir. Bu yanlis yoldur. Asil ipucu **bir onceki job'dadir**:

```
--- kur:bagimliliklar ---
Uploading artifacts for successful job
WARNING: node_modules/: no matching files. Ensure that the artifact path is relative to the working directory
ERROR: No files to upload
```

Bu job **yesil bitmistir**. Katilimci yesil job'in log'una bakmayi akil etmelidir.
Ogretilecek aliskanlik: **basarisiz job'un girdisini ureten job'a bak.**

Ikinci ipucu, test job'inda indirilen artifact'in bos olmasidir:

```
Downloading artifacts for kur:bagimliliklar (2481)...
Downloading artifacts from coordinator... ok
```

Kac dosya indirildigi yazmaz; `ls api/node_modules` ile bakildiginda dizin yoktur.

## Kok neden

```yaml
kur:bagimliliklar:
  script:
    - cd api          # kabuk dizini degistirir
    - npm ci
  artifacts:
    paths:
      - node_modules/ # <-- ama artifact yollari HER ZAMAN depo kokune goredir
```

`script` icindeki `cd` artifact yollarini etkilemez. GitLab artifact yollarini
`$CI_PROJECT_DIR` koku uzerinden cozer.

## Duzeltme

```yaml
  artifacts:
    paths:
      - api/node_modules/
    expire_in: 1 hour
```

Daha iyisi: bagimliliklari artifact yerine `cache` ile tasimak. Artifact her job'da
sifirdan yuklenip indirilir; node_modules bunun icin agirdir.

```yaml
.node_cache: &node_cache
  cache:
    key:
      files:
        - api/package-lock.json
    paths:
      - api/node_modules/
```

## Nasil dogrulanir

Test job'inin basina gecici bir kontrol koyun:

```yaml
    - ls -la api/node_modules | head -5 || echo "node_modules YOK"
```

## Onlem

Artifact ureten her job'in sonuna dosyanin gercekten olustugunu kontrol eden bir satir
koymak. `ERROR: No files to upload` satirini pipeline'i kirmayan bir uyari olarak birakmamak.
