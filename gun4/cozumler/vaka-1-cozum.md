# Vaka 1 - Cozum

**Hata sinifi:** Kod kaynakli.

**Dogru cevap:** `src/toplam.js` dosyasinin 9. satirinda `reduce` cagrisinin
kapanis parantezi eksik.

**Tek cumlelik aciklama:** Pipeline dogru calisiyor, hatayi bulan da o; sorun
pipeline'da degil commit'te.

**Logda aranacak satir:**

```
SyntaxError: /builds/root/ci-demo-bozuk/src/toplam.js: Unexpected token, expected "," (9:78)
```

Jest testleri calistiramadan dusuyor: "Test suite failed to run". Bu ifade
"test kirmizi" ile ayni sey degil - dosya yorumlanamiyor bile.

**Duzeltilmis hal:**

```js
  const araToplam = kalemler.reduce((acc, k) => acc + k.birimFiyat * k.adet, 0);
```

**Sinifta vurgulanacak:** Hatanin dosya adi ve satir numarasi logda yaziyor.
Troubleshooting'in ilk adimi log okumak; ikinci adim degil.
