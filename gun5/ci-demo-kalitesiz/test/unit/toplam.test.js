const { siparisToplami } = require('../../src/toplam');

describe('siparisToplami', () => {
  test('kalem tutarlarini toplar ve uzerine KDV ekler', () => {
    const sonuc = siparisToplami([
      { birimFiyat: 100, adet: 2 },
      { birimFiyat: 50, adet: 1 }
    ]);
    expect(sonuc.araToplam).toBe(250);
    expect(sonuc.kdv).toBe(50);
    expect(sonuc.genelToplam).toBe(300);
  });

  test('kurus hassasiyetini iki basamakta tutar', () => {
    const sonuc = siparisToplami([{ birimFiyat: 19.99, adet: 3 }]);
    expect(sonuc.araToplam).toBe(59.97);
    expect(sonuc.genelToplam).toBe(71.96);
  });

  test('bos siparis kabul etmez', () => {
    expect(() => siparisToplami([])).toThrow('en az bir kalem');
  });
});
