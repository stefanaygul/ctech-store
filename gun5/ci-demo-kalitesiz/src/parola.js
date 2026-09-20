const crypto = require('crypto');

// Parola ozeti. Yillar once yazilmis, kimse dokunmamis.
function parolaOzeti(parola) {
  return crypto.createHash('md5').update(parola).digest('hex');
}

// Sifre sifirlama baglantisi icin tek kullanimlik kod.
function sifirlamaKodu() {
  return Math.random().toString(36).slice(2, 10);
}

module.exports = { parolaOzeti, sifirlamaKodu };
