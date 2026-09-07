# Vaka 1 - Kod kaynakli

**Tek cumlelik teshis:** `api/src/domain/pricing.js` icinde kapanmamis bir sus parantezi var;
pipeline dogru calisiyor, kod bozuk.

## Sinif

Kod kaynakli. Pipeline'da hicbir sey degismedi, `.gitlab-ci.yml`e dokunulmadi.

## Log'da nereye bakilir

Jest'in "Jest encountered an unexpected token" blogu 20 satirlik genel bir tavsiye metnidir
ve katilimcilarin cogu burada Babel/TypeScript yapilandirmasi aramaya baslar. Asil bilgi
o metnin **altindaki** `Details:` blogundadir:

```
Details:

SyntaxError: /builds/egitim/katilimci01-ctech-store/api/src/domain/pricing.js: Unexpected token (48:0)

  46 |   calculateOrderTotal
  47 | };
> 48 |
     | ^
```

Ogretilecek aliskanlik: **log'u sondan basa oku.** Uzun uyari bloklarini atla, dosya adi ve
satir numarasi iceren satiri bul.

## Kok neden

```js
function calculateShipping(subtotal) {
  if (subtotal >= FREE_SHIPPING_THRESHOLD) {
    return 0;
  } else {
    return SHIPPING_FEE;
}                                  // <-- fonksiyonu kapatan parantez eksik
```

Dosya bu haliyle ayristirilamadigi icin onu import eden test dosyasi da calismiyor.
`Test Suites: 1 failed, 2 passed` satiri bunu gosterir: diger iki test dosyasi calisti.

## Duzeltme

Eksik parantezi ekleyin:

```js
function calculateShipping(subtotal) {
  if (subtotal >= FREE_SHIPPING_THRESHOLD) {
    return 0;
  } else {
    return SHIPPING_FEE;
  }
}
```

Ayni sonucu veren daha kisa hali:

```js
function calculateShipping(subtotal) {
  return subtotal >= FREE_SHIPPING_THRESHOLD ? 0 : SHIPPING_FEE;
}
```

## Yerelde nasil dogrulanir (push etmeden)

```bash
cd api
node --check src/domain/pricing.js
npm test
```

## Onlem

Bu vakanin dersi, pipeline'in hatayi **yakalamasinin dogru davranis oldugu**dur.
Onlem pipeline'i degistirmek degil, geri bildirimi one cekmektir:
pre-commit hook ile `node --check`, editor'de lint, merge request zorunlulugu.
