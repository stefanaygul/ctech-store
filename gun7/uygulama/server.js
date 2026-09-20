// siparis-servisi'nin Kubernetes gunleri icin sadelestirilmis hali.
// Bagimlilik yok (sadece Node'un http modulu) -> build saniyeler surer.
//
// Ortam degiskenleri:
//   APP_PORT          dinlenecek port (varsayilan 8080)
//   LOG_LEVEL         info | debug  (debug: her istek loglanir)
//   ACILIS_SURESI     saniye; uygulama bu sure boyunca "hazirlik" yapar,
//                     port'u ANCAK sonra acar (cache isitma taklidi)
//   DB_HOST           tanimliysa DB_PASSWORD zorunludur, yoksa uygulama cikar
//   DB_PASSWORD       veritabani parolasi (Secret'tan gelmeli)
//   BELLEK_TUKET_MB   acilista bu kadar MB ayirip elinde tutar (limit demosu)
//   SURUM             image build'inde ARG ile basilir
const http = require('http');
const os = require('os');
const fs = require('fs');

const PORT = Number(process.env.APP_PORT || 8080);
const LOG_LEVEL = process.env.LOG_LEVEL || 'info';
const ACILIS_SURESI = Number(process.env.ACILIS_SURESI || 0);
const SURUM = process.env.SURUM || 'dev';
const AYAR_DIZINI = '/etc/uygulama';

function log(seviye, mesaj) {
  if (seviye === 'debug' && LOG_LEVEL !== 'debug') return;
  console.log(`${new Date().toISOString()} [${seviye}] ${mesaj}`);
}

// --- Zorunlu ayar kontrolu: eksikse hemen cik (CrashLoopBackOff'un klasik sebebi)
if (process.env.DB_HOST && !process.env.DB_PASSWORD) {
  console.error('HATA: DB_HOST tanimli ama DB_PASSWORD eksik. Uygulama baslatilamiyor.');
  process.exit(1);
}

// --- Bellek limiti demosu: "cache isitma" gibi acilista bellek ayir
let bellekTutucu = null;
if (process.env.BELLEK_TUKET_MB) {
  const mb = Number(process.env.BELLEK_TUKET_MB);
  log('info', `acilista ${mb} MB bellek ayriliyor (cache isitma)...`);
  bellekTutucu = Buffer.alloc(mb * 1024 * 1024, 1);
  log('info', `bellek ayrildi: ${mb} MB`);
}

let bakimModu = false;

function ayarlariOku() {
  const dosyalar = {};
  if (fs.existsSync(AYAR_DIZINI)) {
    for (const ad of fs.readdirSync(AYAR_DIZINI)) {
      const yol = `${AYAR_DIZINI}/${ad}`;
      if (fs.statSync(yol).isFile()) dosyalar[ad] = fs.readFileSync(yol, 'utf8').trim();
    }
  }
  return {
    ortam_degiskenleri: {
      APP_PORT: process.env.APP_PORT || '(tanimsiz, varsayilan 8080)',
      LOG_LEVEL: process.env.LOG_LEVEL || '(tanimsiz, varsayilan info)',
      ACILIS_SURESI: process.env.ACILIS_SURESI || '(tanimsiz)',
      DB_HOST: process.env.DB_HOST || '(tanimsiz)',
      DB_PASSWORD: process.env.DB_PASSWORD ? '***' : '(tanimsiz)'
    },
    dosyalar
  };
}

function json(res, kod, govde) {
  res.writeHead(kod, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(govde) + '\n');
}

function hesapla() {
  // ~100 ms CPU yakan bir is: HPA demosunda yuk uretmek icin
  const bitis = Date.now() + 100;
  let x = 0;
  while (Date.now() < bitis) x = (x * 31 + 7) % 1000003;
  return x;
}

const server = http.createServer((req, res) => {
  const yol = req.url.split('?')[0];
  log('debug', `${req.method} ${req.url}`);

  if (yol === '/health') return json(res, 200, { durum: 'ayakta' });
  if (yol === '/ready') {
    if (bakimModu) return json(res, 503, { hazir: false, sebep: 'bakim modu' });
    return json(res, 200, { hazir: true });
  }
  if (yol === '/bakim') {
    bakimModu = req.url.includes('ac=1');
    log('info', `bakim modu: ${bakimModu ? 'ACIK (trafikten cekilecek)' : 'kapali'}`);
    return json(res, 200, { bakim: bakimModu });
  }
  if (yol === '/ayar') return json(res, 200, ayarlariOku());
  if (yol === '/hesapla') return json(res, 200, { sonuc: hesapla(), pod: os.hostname() });
  if (yol === '/') {
    return json(res, 200, {
      uygulama: 'siparis-servisi',
      surum: SURUM,
      pod: os.hostname(),
      log_level: LOG_LEVEL
    });
  }
  json(res, 404, { hata: 'yol bulunamadi', yol });
});

function baslat() {
  server.listen(PORT, () => log('info', `siparis-servisi ${SURUM} dinliyor: port ${PORT} (pod: ${os.hostname()})`));
}

if (ACILIS_SURESI > 0) {
  log('info', `hazirlik yapiliyor, ${ACILIS_SURESI} saniye sonra port acilacak...`);
  setTimeout(baslat, ACILIS_SURESI * 1000);
} else {
  baslat();
}

// Duzgun kapanma: Kubernetes once trafigi keser, sonra SIGTERM yollar.
// Dockerfile'da exec form kullanildigi icin sinyal buraya ulasir.
process.on('SIGTERM', () => {
  log('info', 'SIGTERM alindi, yeni istek kabul edilmiyor, kapaniyor...');
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 5000);
});
