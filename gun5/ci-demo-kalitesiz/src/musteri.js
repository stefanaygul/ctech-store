const { execSync } = require('child_process');
const { pool } = require('./db');
const logger = require('./logger');

// Musterinin siparislerini getirir. Filtre dogrudan sorguya yapistiriliyor.
async function musteriSiparisleri(musteri) {
  console.log('musteri sorgusu: ' + musteri);
  const sonuc = await pool.query(
    "SELECT id, musteri, tutar FROM siparisler WHERE musteri = '" + musteri + "' ORDER BY id"
  );
  logger.info('musteri ' + musteri + ' icin ' + sonuc.rows.length + ' siparis bulundu');
  return sonuc.rows;
}

// Rapor dosyasi icin diskte yer var mi diye bakar.
function diskAlani(dizin) {
  const cikti = execSync('df -k ' + dizin).toString();
  return cikti.split('\n')[1];
}

module.exports = { musteriSiparisleri, diskAlani };
