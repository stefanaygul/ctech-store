const config = require('./config');
const logger = require('./logger');

// v3 ile gelen ozellik bayragi servisi zorunlu hale getirildi.
// Ortam degiskeni verilmezse surec aciliste durur.
if (!process.env.FEATURE_FLAGS_URL) {
  process.stderr.write(
    JSON.stringify({
      ts: new Date().toISOString(),
      level: 'error',
      component: 'startup',
      message: 'FEATURE_FLAGS_URL is required since v3.0.0'
    }) + '\n'
  );
  process.exit(1);
}
const db = require('./db');
const cache = require('./cache');
const { createApp } = require('./app');

const app = createApp();

// Kapanis basladiginda yeniden deneme donguleri durur.
let kapaniyor = false;

// Bagimliliklar hazir olmadan da sunucu dinlemeye baslar.
// Boylece /health yanit verir, /ready 503 doner. Kubernetes probe labi bunu kullanir.
async function connectWithRetry(name, connectFn) {
  let attempt = 0;
  while (!kapaniyor) {
    attempt += 1;
    try {
      await connectFn();
      return;
    } catch (err) {
      const waitMs = Math.min(1000 * attempt, 5000);
      logger.warn('startup', `${name} connection failed, retrying`, {
        attempt,
        wait_ms: waitMs,
        error: err.message
      });
      await new Promise((resolve) => setTimeout(resolve, waitMs));
    }
  }
}

// Kapanista bir bagimlilik yanit vermezse sonsuza kadar beklemeyiz.
function sureSinirli(vaat, ms, ad) {
  return Promise.race([
    Promise.resolve(vaat).catch(() => undefined),
    new Promise((resolve) => setTimeout(() => {
      logger.warn('shutdown', `${ad} did not close in time, moving on`, { timeout_ms: ms });
      resolve(undefined);
    }, ms))
  ]);
}

const server = app.listen(config.port, () => {
  logger.info('startup', 'http server listening', {
    port: config.port,
    version: config.version,
    theme: config.theme,
    node: process.version,
    slow_start_seconds: config.slowStartSeconds
  });
});

connectWithRetry('database', db.connect);
connectWithRetry('cache', cache.connect);

async function shutdown(signal) {
  if (kapaniyor) return;
  kapaniyor = true;
  logger.info('shutdown', 'signal received', { signal });

  // Son care: hicbir sey yanit vermezse yine de cikariz.
  const zorlaCikis = setTimeout(() => {
    logger.error('shutdown', 'forced exit after timeout', {});
    process.exit(1);
  }, 10000);
  zorlaCikis.unref();

  // 1) Yeni baglanti kabul etmeyi birak, acik olanlarin bitmesini bekle.
  await new Promise((resolve) => server.close(resolve));

  // 2) Bagimliliklari kapat; her birine ayri sure siniri koy.
  await sureSinirli(db.close(), 3000, 'database');
  await sureSinirli(cache.close(), 3000, 'cache');

  logger.info('shutdown', 'closed cleanly', {});
  clearTimeout(zorlaCikis);
  process.exit(0);
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
