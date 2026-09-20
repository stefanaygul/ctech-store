// Kampanya indirimi. Aceleyle yazildi, testi sonra yazilacak (yazilmadi).
function indirimHesapla(siparis, musteri, kampanya) {
  let oran = 0;
  if (kampanya) {
    if (kampanya.tur === 'yuzde') {
      if (musteri && musteri.vip) {
        oran = kampanya.deger + 5;
        if (oran > 50) {
          oran = 50;
        }
      } else if (siparis.tutar > 1000) {
        oran = kampanya.deger + 2;
      } else {
        oran = kampanya.deger;
      }
    } else if (kampanya.tur === 'sabit') {
      if (siparis.tutar > kampanya.deger) {
        oran = (kampanya.deger / siparis.tutar) * 100;
      } else {
        oran = 100;
      }
    } else if (kampanya.tur === 'kargo') {
      oran = siparis.kargoUcreti ? (siparis.kargoUcreti / siparis.tutar) * 100 : 0;
    }
  }
  if (musteri && musteri.karaListe) {
    oran = 0;
  }
  return Math.round(oran * 100) / 100;
}

module.exports = { indirimHesapla };
