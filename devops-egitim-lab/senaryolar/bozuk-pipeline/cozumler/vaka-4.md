# Vaka 4 - Altyapi

**Tek cumlelik teshis:** Sorun depoda degil runner ortaminda; registry adi cozulemiyor
(Belirti A) ya da runner diski dolu (Belirti B).

## Sinif

Altyapi. Bu sinifin imzasi **tutarsizliktir**: ayni commit bazen gecer bazen gecmez,
ya da bir job basarili gorunurken sonraki job aciklanamayan bir hatayla duser.

## Belirti A - registry adi cozulemiyor

```
$ docker build --tag "$IMAJ_API:$CI_COMMIT_SHORT_SHA" api
Successfully built 9eb2dd8ba09a
$ docker push "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
failed to do request: Head "https://registry.egitim.internal:5050/v2/...":
  dial tcp: lookup registry.egitim.internal: no such host
```

### Log'da nereye bakilir

Ayirt edici nokta: **build basarili, push basarisiz.** Kod derlendi, imaj olustu.
Sorun ancak aga cikildiginda ortaya cikti. Kod ya da pipeline mantigi bunu aciklayamaz.

Ikinci ipucu `no such host`: bu bir yetki hatasi (401/403) degil, bir **isim cozumleme**
hatasidir. Kimlik bilgisi aramak bos zaman kaybidir.

### Kok neden

Adres `registry.egitim.internal` yazilmis; dogrusu `registry.egitim.local`.
Sahada ayni belirtiyi ureten gercek nedenler:

- Runner container'i host'un `/etc/hosts` dosyasini gormez; runner
  `--docker-extra-hosts` ile kaydedilmemistir.
- DNS sunucusu degismis, kayit guncellenmemistir.
- Registry servisi kapali ya da port kapali.

### Duzeltme

```yaml
variables:
  IMAJ_API: "$CI_REGISTRY_IMAGE/api"
```

`$CI_REGISTRY_IMAGE` degiskenini GitLab uretir; adresi elle yazmak bu hatanin kaynagidir.

Runner tarafinda ad cozumlemesini garantilemek icin kayit sirasinda:

```bash
gitlab-runner register \
  --docker-extra-hosts "gitlab.egitim.local:<EGITMEN_IP>" \
  --docker-extra-hosts "registry.egitim.local:<EGITMEN_IP>"
```

### Nasil dogrulanir

```bash
docker run --rm alpine:3.20 getent hosts registry.egitim.local || echo "cozulemedi"
curl -sSf http://registry.egitim.local:5050/v2/ -o /dev/null && echo "registry ayakta"
```

## Belirti B - runner diski dolu

```
$ npm ci
npm warn tar TAR_ENTRY_ERROR ENOSPC: no space left on device, write
npm warn tar TAR_ENTRY_ERROR ENOSPC: no space left on device, write
```

### Log'da nereye bakilir

Bu belirtinin tehlikeli tarafi: satirlar `npm warn` ile basliyor, `npm error` ile degil.
`npm ci` **cikis kodu 0** dondurur, job **yesil** biter, ama `node_modules` eksiktir.
Hata bir sonraki job'da, hicbir sey degismemis gibi gorunen bir yerde patlar.
Ayni commit yeniden denendiginde bazen gecer: disk o an biraz bosalmistir.

Ogretilecek aliskanlik: **"bazen calisiyor" cumlesini duyunca altyapiya bak.**

### Kok neden

Runner'in calisma dizini ve Docker katman deposu ayni diski paylasir. Her pipeline
yeni imaj katmanlari ve cache birakir; kimse temizlemez.

### Duzeltme

Once yer acin:

```bash
df -h /
docker system df
docker system prune -af --volumes    # DIKKAT: kullanilmayan her seyi siler
```

Kalici cozum:

```bash
# Runner makinesinde gunluk temizlik
cat > /etc/cron.daily/docker-temizlik <<'EOS'
#!/bin/sh
docker system prune -af --filter "until=24h" >/dev/null 2>&1
EOS
chmod +x /etc/cron.daily/docker-temizlik
```

GitLab tarafinda artifact saklama suresini kisaltin (`expire_in: 1 hour` gibi)
ve eski job artifact'larini duzenli silin.

### Onlem

- Runner makinelerinde disk kullanimi icin alarm kurmak (Gun 10'da bunu Prometheus ile yapiyoruz).
- Temizligi zamanlanmis gorev haline getirmek.
- Uyari uretip cikis kodu 0 donen komutlari pipeline'da acikca kontrol etmek:

```yaml
    - npm ci
    - test -d node_modules/.bin || { echo "node_modules eksik"; exit 1; }
```
