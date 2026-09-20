# Vaka 2 - Cozum

**Hata sinifi:** Pipeline konfigurasyonu.

**Dogru cevap:** `build` job'inin `artifacts.paths` degeri `node-modules/`
yazilmis; dizinin adi `node_modules/`.

**Tek cumlelik aciklama:** Build yesil donuyor cunku artifact yolunun bos
olmasi job'i dusurmez, sadece uyari verir; fatura bir sonraki job'a cikiyor.

**Logda aranacak satirlar:**

```
sh: jest: not found
ERROR: Job failed: exit code 127
```

Build job'inin logunda ise su uyari var - asil ipucu orada (`vaka-2/log-build.txt`):

```
WARNING: node-modules/: no matching files. Ensure that the artifact path is relative to the working directory (/builds/root/ci-demo-bozuk)
ERROR: No files to upload
Job succeeded
```

Son iki satir yan yana duruyor: dosya yuklenemedi, ama job basarili sayildi.

**Duzeltilmis hal:**

```yaml
  artifacts:
    paths:
      - node_modules/
    expire_in: 1 hour
```

**Sinifta vurgulanacak:** Kirmizi job her zaman hatanin ciktigi yer degildir.
Zincirde bir onceki job'in uyarilarini okumadan tani konmaz.
