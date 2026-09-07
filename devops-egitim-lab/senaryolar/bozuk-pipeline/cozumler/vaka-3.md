# Vaka 3 - Arac uyumsuzlugu

**Tek cumlelik teshis:** Test job'i `node:18-alpine` imajini kullaniyor, uygulama ise
Node 20 istiyor; yerelde gecen kurulum runner'da EBADENGINE ile duruyor.

## Sinif

Arac uyumsuzlugu. Kod dogru, pipeline mantigi dogru, altyapi saglikli.
Fark yalnizca **calisma ortaminda**.

## Log'da nereye bakilir

Bu vakanin log'u nadiren rastlanacak kadar acik konusur:

```
npm error code EBADENGINE
npm error notsup Required: {"node":">=20"}
npm error notsup Actual:   {"npm":"10.8.2","node":"v18.20.8"}
```

Yine de sinifi dogru koymak icin katilimcinin sunu yapmasi gerekir:
**ayni komutu yerelde calistirip surumleri karsilastirmak.**

```bash
node --version     # v20.20.2
```

`Required` ve `Actual` satirlarinin yan yana durmasi bu sinifin imzasidir.
Bu netlik `api/.npmrc` icindeki `engine-strict=true` ayarindan gelir; o ayar olmasaydi
npm yalnizca uyari verir, kurulum devam eder ve hata cok daha ileride,
cok daha anlasilmaz bicimde cikardi.

## Kok neden

```yaml
test:birim:
  stage: test
  image: node:18-alpine     # <-- Dockerfile node:20-alpine kullaniyor
```

Ayni depoda **iki farkli Node surumu** var: biri job image'inda, digeri Dockerfile'da.
Ikisi ayrildigi anda "benim makinemde calisiyor" vakasi dogar.

## Duzeltme

Job image'ini uygulamanin gercek calisma zamaniyla hizalayin:

```yaml
test:birim:
  stage: test
  image: node:20-alpine
```

Kalici cozum, surumu tek yerde tanimlamaktir:

```yaml
variables:
  NODE_IMAJ: "node:20-alpine"

test:birim:
  image: $NODE_IMAJ
```

Ayni degeri Dockerfile'da da `ARG NODE_VERSION` ile tutup CI'dan gecirmek daha da iyidir.

## Nasil dogrulanir

Her job'in basina surum yazdiran bir satir koyun; teshis suresini dakikalardan saniyelere indirir:

```yaml
  before_script:
    - node --version
    - npm --version
```

## Onlem

- Calisma zamani surumunu tek bir kaynaktan (`.nvmrc`, `ARG`, `variables`) beslemek.
- `package.json` icindeki `engines` alanini `engine-strict=true` ile baglayici yapmak.
- Temel imaj yukseltmelerini ayri bir merge request olarak yapip pipeline'i izlemek.
