# Modul 3 ipuclari - Dockerfile yazimi

Iskeleti (`api/Dockerfile.iskelet`) doldururken takilirsaniz buraya bakin.
Sirayla okuyun; hepsini birden okumayin.

## Ipucu 1 - WORKDIR

Container icinde uygulamanin yasayacagi bir dizin secin. Kok dizine
(`/`) dosya kopyalamayin. Yaygin secim: `/app`.

`WORKDIR` dizin yoksa olusturur; ayrica sonraki `COPY`, `RUN` ve `CMD`
komutlarinin calisma dizinini belirler.

## Ipucu 2 - Neden once package.json kopyalanir

Docker her talimati bir katman olarak onbellege alir. Bir katman degisirse
ondan **sonraki** tum katmanlar yeniden calisir.

Kaynak kodu once kopyalarsaniz, `src/` icindeki tek satirlik degisiklik
`npm ci` katmanini gecersiz kilar ve bagimliliklar her build'de bastan kurulur.
Once sadece `package.json` ve `package-lock.json` kopyalayip `npm ci`
calistirirsaniz, bagimlilik katmani ancak bagimliliklar degisince yenilenir.

Kopyalanacak iki dosya: `package.json`, `package-lock.json`.
Hedef olarak `./` yazabilirsiniz (WORKDIR'e gore).

## Ipucu 3 - npm ci mi npm install mi

`npm install` `package.json` icindeki aralik tanimlarini (`^4.19.2` gibi)
yeniden cozer; ayni Dockerfile farkli zamanlarda farkli surumler kurabilir.

`npm ci` `package-lock.json`'a **birebir** uyar ve `node_modules` dizinini
sifirdan kurar. CI ve imaj build'i icin dogru olan budur.

Uretim imajinda test araclarina ihtiyaciniz yok:

```
npm ci --omit=dev
```

## Ipucu 4 - Ne kopyalanmali

Uygulamanin calismasi icin gereken en az sey: `src/` dizini.
`test/` dizinini uretim imajina koymayin.

## Ipucu 5 - EXPOSE gercekten port acar mi

Hayir. `EXPOSE` yalnizca belgeleme ve arac ipucudur. Portu disariya asil acan
`docker run -p` parametresidir. Yine de yazin; imaji kullanan kisi hangi porta
baglanacagini bu satirdan ogrenir.

Uygulamanin varsayilan portu `api/src/config.js` icinde: 3000.

## Ipucu 6 - CMD nasil yazilir

Iki bicim var:

```dockerfile
CMD node src/index.js          # shell bicimi: /bin/sh -c ile calisir
CMD ["node", "src/index.js"]   # exec bicimi: dogrudan calisir
```

**Exec bicimini kullanin.** Shell biciminde uygulama `sh` surecinin altinda
calisir ve `docker stop` ile gelen SIGTERM sinyali uygulamaya ulasmaz.
Gun 8'de graceful shutdown'a bakacagiz; o zaman bu fark onemli olacak.

## Tam cevap

Cozumu simdi acmayin. Modul 4 sonunda kendi yazdiginizla karsilastirmak icin
`lablar/gun-02/cozum/api/Dockerfile` dosyasina bakabilirsiniz.
Once kendiniz deneyin; calistirdiktan sonra karsilastirin.
