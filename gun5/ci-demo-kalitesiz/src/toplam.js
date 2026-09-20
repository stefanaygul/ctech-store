// Siparis tutari hesabi. Saf fonksiyon: DB, HTTP, saat yok.
// Unit testin bu kadar kolay yazilabilmesinin sebebi bu ayrim.
const KDV_ORANI = 0.20;

function siparisToplami(kalemler, kdvOrani = KDV_ORANI) {
  if (!Array.isArray(kalemler) || kalemler.length === 0) {
    throw new Error('siparis en az bir kalem icermeli');
  }
  const araToplam = kalemler.reduce((acc, k) => acc + k.birimFiyat * k.adet, 0);
  const kdv = araToplam * kdvOrani;
  // Kurus hassasiyeti: iki basamaga yuvarlanmazsa 0.1 + 0.2 problemi faturaya yansir.
  return {
    araToplam: yuvarla(araToplam),
    kdv: yuvarla(kdv),
    genelToplam: yuvarla(araToplam + kdv)
  };
}

function yuvarla(sayi) {
  return Math.round(sayi * 100) / 100;
}

module.exports = { siparisToplami, KDV_ORANI };
