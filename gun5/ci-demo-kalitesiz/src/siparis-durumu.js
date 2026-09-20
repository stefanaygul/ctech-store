// Siparisin gosterilecek durumunu hesaplar.
// Bu fonksiyon zamanla buyumus: her yeni kural bir if daha eklemis.
function durumHesapla(siparis, musteri, ayarlar) {
  let durum = 'bilinmiyor';
  let oncelik = 0;
  let not = '';

  if (siparis) {
    if (siparis.odendi) {
      if (siparis.kargolandi) {
        if (siparis.teslimEdildi) {
          durum = 'tamamlandi';
          if (siparis.iadeTalebi) {
            if (siparis.iadeOnaylandi) {
              durum = 'iade-edildi';
              oncelik = 2;
            } else {
              durum = 'iade-bekliyor';
              oncelik = 3;
              if (musteri && musteri.vip) {
                oncelik = 5;
                not = 'vip iade';
              }
            }
          }
        } else {
          durum = 'yolda';
          if (siparis.kargoGecikti) {
            oncelik = 4;
            if (musteri && musteri.vip) {
              oncelik = 6;
              not = 'vip gecikme';
            } else if (ayarlar && ayarlar.gecikmeBildirimi) {
              not = 'gecikme bildirimi gonderilecek';
            }
          }
        }
      } else {
        durum = 'hazirlaniyor';
        if (siparis.stokBekliyor) {
          durum = 'stok-bekliyor';
          oncelik = 3;
          if (ayarlar && ayarlar.stokUyariEsigi && siparis.bekleyenGun > ayarlar.stokUyariEsigi) {
            oncelik = 5;
            not = 'stok uyari esigi asildi';
          }
        }
      }
    } else {
      if (siparis.odemeDenemesi > 3) {
        durum = 'odeme-basarisiz';
        oncelik = 4;
      } else if (siparis.odemeBekliyor) {
        durum = 'odeme-bekliyor';
        oncelik = 1;
        if (siparis.olusturuldu && Date.now() - siparis.olusturuldu > 3 * 24 * 60 * 60 * 1000) {
          durum = 'zaman-asimi';
          oncelik = 2;
        }
      } else {
        durum = 'taslak';
      }
    }
  }

  if (musteri && musteri.karaListe) {
    durum = 'engellendi';
    oncelik = 9;
    not = 'kara liste';
  }

  return { durum, oncelik, not };
}

module.exports = { durumHesapla };
