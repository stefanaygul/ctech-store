// frontend: kullanicidan istegi alir, api servisini (web) cagirir.
// Iki servisli uygulama: iz demosu icin tek servis yetmez.
//
// TEK ZORUNLULUK (Istio izleme icin): gelen iz basliklarini giden istege KOPYALA.
// Sidecar iz parcalarini uretir ama zinciri baglayan bu kopyalama; yapilmazsa her servis ayri iz uretir.
const express = require('express');
const os = require('os');

const PORT = Number(process.env.APP_PORT || 8080);
const API = process.env.API_ADRES || 'http://web';          // cluster ici Service adi (Gun 7: isimle erisim)
const SURUM = process.env.SURUM || 'dev';
const SERVIS = 'frontend';
const IZ_BASLIKLARI = ['x-request-id', 'x-b3-traceid', 'x-b3-spanid', 'x-b3-parentspanid', 'x-b3-sampled', 'x-b3-flags', 'traceparent', 'tracestate'];

function log(seviye, mesaj, ek = {}) {
  console.log(JSON.stringify({ zaman: new Date().toISOString(), seviye, servis: SERVIS, surum: SURUM, mesaj, ...ek }));
}

const app = express();
app.use((req, res, next) => {
  // iz kimligi: B3 basligi (x-b3-traceid) ya da W3C traceparent'in (00-<traceid>-<spanid>-01) ikinci parcasi
  const tp = (req.get('traceparent') || '').split('-')[1];
  req.kimlik = { istek_id: req.get('x-request-id') || '-', trace_id: req.get('x-b3-traceid') || tp || '-' };
  req.izBasliklari = {};
  for (const b of IZ_BASLIKLARI) if (req.get(b)) req.izBasliklari[b] = req.get(b);
  const bas = Date.now();
  res.on('finish', () => {
    if (res.statusCode < 500 && (req.path === '/health' || req.path === '/ready')) return;
    log(res.statusCode >= 500 ? 'error' : 'info', `${req.method} ${req.path} -> ${res.statusCode}`,
      { ...req.kimlik, yol: req.path, durum: res.statusCode, sure_ms: Date.now() - bas, ...(res.hataSebebi ? { hata: res.hataSebebi } : {}) });
  });
  next();
});

// api'ye istek: iz basliklari kopyalanarak
async function apiCagir(req, yol) {
  const cevap = await fetch(API + yol, { headers: req.izBasliklari });
  const govde = await cevap.json().catch(() => ({}));
  if (!cevap.ok) { const e = new Error(govde.hata || `api ${cevap.status}`); e.durum = cevap.status; throw e; }
  return govde;
}

app.get('/health', (req, res) => res.json({ durum: 'ayakta' }));
app.get('/ready', (req, res) => res.json({ hazir: true }));
// Sidecar'in uygulamaya ilettigi basliklar (iz kimlikleri burada gorulur)
app.get('/basliklar', (req, res) => res.json(req.headers));
app.get('/', async (req, res) => {
  try {
    const api = await apiCagir(req, '/');
    res.json({ uygulama: 'siparis-frontend', surum: SURUM, pod: os.hostname(), api });
  } catch (e) { res.hataSebebi = `api cevap vermedi: ${e.message}`; res.status(502).json({ hata: res.hataSebebi }); }
});
// Bir siparis: once hesapla, sonra siparis olustur (iki api cagrisi = izde iki alt adim)
app.get('/siparis', async (req, res) => {
  try {
    const hesap = await apiCagir(req, '/hesapla');
    const siparis = await apiCagir(req, '/siparis');
    res.json({ ...siparis, hesap: hesap.sonuc, frontend_pod: os.hostname() });
  } catch (e) { res.hataSebebi = `siparis olusturulamadi: ${e.message}`; res.status(e.durum || 502).json({ hata: res.hataSebebi }); }
});
// Yavas yol: api'nin yapay gecikmeli ucunu cagirir (izde uzun adim)
app.get('/yavas', async (req, res) => {
  try { res.json(await apiCagir(req, `/yavas?ms=${req.query.ms || 800}`)); }
  catch (e) { res.hataSebebi = e.message; res.status(502).json({ hata: res.hataSebebi }); }
});
app.use((req, res) => res.status(404).json({ hata: 'yol bulunamadi', yol: req.path }));

const server = app.listen(PORT, () => log('info', `frontend ${SURUM} dinliyor: port ${PORT}, api=${API}`));
process.on('SIGTERM', () => { log('info', 'SIGTERM alindi, kapaniyor'); server.close(() => process.exit(0)); setTimeout(() => process.exit(0), 5000); });
