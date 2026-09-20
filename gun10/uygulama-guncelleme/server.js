// siparis-servisi (K8s surumu) — 1.6.0'dan itibaren express uzerinde.
// Uc noktalar ve davranislar Gun 7-8'deki ile birebir ayni; sadece HTTP
// katmani express'e tasindi (gercek bir bagimlilik: bagimlilik taramasi icin).
//
// Ortam degiskenleri:
//   APP_PORT          dinlenecek port (varsayilan 8080)
//   LOG_LEVEL         info | debug  (debug: her istek loglanir)
//   ACILIS_SURESI     saniye; port ANCAK bu sure sonra acilir (cache isitma taklidi)
//   DB_HOST           tanimliysa DB_PASSWORD zorunludur, yoksa uygulama cikar
//   DB_PASSWORD       veritabani parolasi (Secret'tan gelmeli)
//   BELLEK_TUKET_MB   acilista bu kadar MB ayirip elinde tutar (limit demosu)
//   SURUM             image build'inde ARG ile basilir
const express = require('express');
const os = require('os');
const fs = require('fs');

const PORT = Number(process.env.APP_PORT || 8080);
const LOG_LEVEL = process.env.LOG_LEVEL || 'info';
const ACILIS_SURESI = Number(process.env.ACILIS_SURESI || 0);
const SURUM = process.env.SURUM || 'dev';
const AYAR_DIZINI = '/etc/uygulama';

const SERVIS = process.env.SERVIS_ADI || 'web';
// 1.7.0: YAPILANDIRILMIS LOG. Her satir bir JSON nesnesi; alanlar sorgulanabilir.
// istek_id  = x-request-id  (Istio sidecar her istege ekler)
// trace_id  = x-b3-traceid  (iz kimligi; Jaeger'daki iz ile ayni)
function log(seviye, mesaj, ek = {}) {
  if (seviye === 'debug' && LOG_LEVEL !== 'debug') return;
  console.log(JSON.stringify({ zaman: new Date().toISOString(), seviye, servis: SERVIS, surum: SURUM, mesaj, ...ek }));
}
const HATA_ORANI = Number(process.env.HATA_ORANI || 0);   // 0.3 = isteklerin %30'u 500 (bilincli hatali surum)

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

function hesapla() {
  // ~100 ms CPU yakan bir is: HPA demosunda yuk uretmek icin
  const bitis = Date.now() + 100;
  let x = 0;
  while (Date.now() < bitis) x = (x * 31 + 7) % 1000003;
  return x;
}

const app = express();
// Her istek: kimlikleri al, bitince JSON log yaz
app.use((req, res, next) => {
  // iz kimligi: B3 basligi (x-b3-traceid) ya da W3C traceparent'in (00-<traceid>-<spanid>-01) ikinci parcasi
  const tp = (req.get('traceparent') || '').split('-')[1];
  req.kimlik = { istek_id: req.get('x-request-id') || '-', trace_id: req.get('x-b3-traceid') || tp || '-' };
  const bas = Date.now();
  res.on('finish', () => {
    const seviye = res.statusCode >= 500 ? 'error' : 'info';
    if (seviye === 'info' && (req.path === '/health' || req.path === '/ready')) return;   // gurultu: probe'lar loglanmaz
    log(seviye, `${req.method} ${req.path} -> ${res.statusCode}`,
      { ...req.kimlik, yol: req.path, durum: res.statusCode, sure_ms: Date.now() - bas, ...(res.hataSebebi ? { hata: res.hataSebebi } : {}) });
  });
  next();
});

app.get('/health', (req, res) => res.json({ durum: 'ayakta' }));
app.get('/ready', (req, res) => {
  if (bakimModu) return res.status(503).json({ hazir: false, sebep: 'bakim modu' });
  res.json({ hazir: true });
});
app.get('/bakim', (req, res) => {
  bakimModu = req.query.ac === '1';
  log('info', `bakim modu: ${bakimModu ? 'ACIK (trafikten cekilecek)' : 'kapali'}`);
  res.json({ bakim: bakimModu });
});
app.get('/ayar', (req, res) => res.json(ayarlariOku()));
// Sidecar'in uygulamaya ilettigi basliklar (iz kimlikleri burada gorulur)
app.get('/basliklar', (req, res) => res.json(req.headers));
app.get('/hesapla', (req, res) => res.json({ sonuc: hesapla(), pod: os.hostname() }));
// Yapay gecikme: iz demosunda "yavas adim" burasi
app.get('/yavas', (req, res) => {
  const ms = Number(req.query.ms || 800);
  setTimeout(() => res.json({ bekledi_ms: ms, pod: os.hostname() }), ms);
});
// Bilincli hata: her istekte 500
app.get('/hata', (req, res) => { res.hataSebebi = 'veritabani baglanti havuzu dolu'; res.status(500).json({ hata: res.hataSebebi }); });
// Rastgele hata orani (hatali surum demosu): HATA_ORANI=0.3 ise /siparis isteklerinin ~%30'u 500
app.get('/siparis', (req, res) => {
  if (Math.random() < HATA_ORANI) { res.hataSebebi = 'odeme servisi zaman asimi'; return res.status(500).json({ hata: res.hataSebebi }); }
  res.json({ siparis_no: Math.floor(Math.random() * 90000) + 10000, durum: 'alindi', pod: os.hostname() });
});
app.get('/', (req, res) => res.json({
  uygulama: 'siparis-servisi',
  surum: SURUM,
  pod: os.hostname(),
  log_level: LOG_LEVEL
}));
app.use((req, res) => res.status(404).json({ hata: 'yol bulunamadi', yol: req.path }));

let server;
function baslat() {
  server = app.listen(PORT, () => log('info', `siparis-servisi ${SURUM} dinliyor: port ${PORT} (pod: ${os.hostname()})`));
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
  if (server) server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 5000);
});
