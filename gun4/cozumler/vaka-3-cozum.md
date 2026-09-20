# Vaka 3 - Cozum

**Hata sinifi:** Arac uyumsuzlugu.

**Dogru cevap:** `default.image` degeri `node:16-alpine`; proje
`package.json` icinde `"engines": { "node": ">=20" }` istiyor.

**Tek cumlelik aciklama:** Kod da pipeline da dogru; calistigi ortam yanlis.

**Logda aranacak satirlar:**

```
npm ERR! code EBADENGINE
npm ERR! notsup Required: {"node":">=20"}
npm ERR! notsup Actual:   {"npm":"8.19.4","node":"v16.20.2"}
```

Bu netlik bedava degil: `.npmrc` icindeki `engine-strict=true` sayesinde
kurulum burada duruyor. O satir olmasaydi npm sadece uyarip devam eder,
hata calisma aninda ve cok daha anlasilmaz bir bicimde cikardi.

**Duzeltilmis hal:**

```yaml
default:
  image: node:20-alpine
  tags:
    - docker
```

**Sinifta vurgulanacak:** "Bende calisiyor" cumlesinin en sik sebebi bu.
Lokal makinedeki surum ile job image'indaki surum ayri iki dunyadir.
