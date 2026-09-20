# Vaka 4 - Cozum

**Hata sinifi:** Altyapi.

**Dogru cevap:** Iki ayri hata birlikte calisiyor:

1. `cache.key` sabit (`npm-paylasimli`) - butun branch'ler ve butun
   commit'ler ayni cache'i paylasiyor.
2. `node_modules/` cache'e alinmis ve kurulum `test -d node_modules ||`
   ile atlanabilir yazilmis.

**Tek cumlelik aciklama:** Bagimlilik listesi degisti ama cache degismedi;
job bir onceki calismanin `node_modules` dizinini bulunca kurulumu hic
yapmadi.

**Logda aranacak satir:**

```
Cannot find module 'dayjs' from 'src/app.js'
```

Build job'i **yesil** - hicbir sey kurmadigi icin hata da vermedi. Bu vakanin
zor olmasinin sebebi bu: kirmizi job ile suclu job arasinda hicbir baglanti
gorunmuyor.

**Duzeltilmis hal:**

```yaml
  cache:
    # Anahtar lock dosyasinin icerigine baglanir: bagimlilik listesi
    # degistigi anda cache de degisir.
    key:
      files:
        - package-lock.json
    paths:
      - .npm/
  script:
    - npm ci --prefer-offline --no-audit --no-fund
```

Iki degisiklik var: anahtar `files:` ile lock dosyasina baglandi ve kurulum
kosulsuz hale geldi. `node_modules/` cache'ten cikarildi; o dizin job'lar
arasinda `artifacts` ile tasinir, `cache` ile degil.

**Sinifta vurgulanacak:** Cache bir hizlandirma aracidir, dogruluk araci
degil. Cache'i silince pipeline yesile donuyorsa, cache'iniz yanlis
anahtarlanmis demektir.

---

## Zehirli cache'i yeniden kurmak

Bu vaka runner'daki `npm-paylasimli` cache'inin **dayjs'siz** bir
`node_modules` icermesine dayanir. Cache silinirse (Settings > CI/CD > Clear
runner caches) branch yesile doner ve vaka bozulur. Yeniden zehirlemek icin
branch'in ilk commit'ini (cache ayari var, dayjs yok) bir kez kosturun:

```bash
cd <calisma-dizini>/ci-demo-bozuk
git fetch origin
git push origin origin/vaka-4~1:refs/heads/cache-isit
```

Pipeline yesil bitince gecici branch'i silin ve vaka-4'u yeniden tetikleyin:

```bash
git push origin --delete cache-isit
```

Pipelines > Run pipeline > `vaka-4`. `unit-test` yeniden
`Cannot find module 'dayjs'` ile duser.
