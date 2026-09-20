// Gunluk ve haftalik rapor. Ikisi ayni gun yazilmis; biri digerinden
// kopyalanmis, sonra kimse birlestirmemis.
function gunlukRapor(siparisler) {
  const satirlar = [];
  let toplam = 0;
  let adet = 0;
  let iptal = 0;
  for (const s of siparisler) {
    if (s.iptal) {
      iptal += 1;
      continue;
    }
    toplam += Number(s.tutar);
    adet += 1;
    satirlar.push(`${s.id};${s.musteri};${Number(s.tutar).toFixed(2)}`);
  }
  const ortalama = adet > 0 ? toplam / adet : 0;
  satirlar.push(`TOPLAM;${adet};${toplam.toFixed(2)}`);
  satirlar.push(`ORTALAMA;;${ortalama.toFixed(2)}`);
  satirlar.push(`IPTAL;${iptal};`);
  return { baslik: 'Gunluk rapor', satirlar, toplam, adet, iptal };
}

function haftalikRapor(siparisler) {
  const satirlar = [];
  let toplam = 0;
  let adet = 0;
  let iptal = 0;
  for (const s of siparisler) {
    if (s.iptal) {
      iptal += 1;
      continue;
    }
    toplam += Number(s.tutar);
    adet += 1;
    satirlar.push(`${s.id};${s.musteri};${Number(s.tutar).toFixed(2)}`);
  }
  const ortalama = adet > 0 ? toplam / adet : 0;
  satirlar.push(`TOPLAM;${adet};${toplam.toFixed(2)}`);
  satirlar.push(`ORTALAMA;;${ortalama.toFixed(2)}`);
  satirlar.push(`IPTAL;${iptal};`);
  return { baslik: 'Haftalik rapor', satirlar, toplam, adet, iptal };
}

module.exports = { gunlukRapor, haftalikRapor };
