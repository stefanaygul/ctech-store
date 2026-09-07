const surum = require('./surum');

function intEnv(name, defaultValue) {
  const raw = process.env[name];
  if (raw === undefined || raw === '') return defaultValue;
  const parsed = Number.parseInt(raw, 10);
  return Number.isNaN(parsed) ? defaultValue : parsed;
}

function boolEnv(name, defaultValue) {
  const raw = process.env[name];
  if (raw === undefined || raw === '') return defaultValue;
  return ['1', 'true', 'yes', 'on'].includes(raw.toLowerCase());
}

const config = {
  port: intEnv('PORT', 3000),
  nodeEnv: process.env.NODE_ENV || 'development',
  version: surum.APP_VERSION,
  theme: surum.APP_THEME,
  title: surum.APP_TITLE,
  instance: process.env.HOSTNAME || 'local',

  db: {
    host: process.env.DB_HOST || 'localhost',
    port: intEnv('DB_PORT', 5432),
    database: process.env.DB_NAME || 'ctech',
    user: process.env.DB_USER || 'ctech',
    password: process.env.DB_PASSWORD || 'ctech',
    poolMax: intEnv('DB_POOL_MAX', 5),
    connectionTimeoutMillis: intEnv('DB_CONNECT_TIMEOUT_MS', 3000)
  },

  redis: {
    url: process.env.REDIS_URL || 'redis://localhost:6379',
    commandTimeoutMs: intEnv('REDIS_COMMAND_TIMEOUT_MS', 500),
    ttlSeconds: intEnv('CACHE_TTL_SECONDS', 30)
  },

  // Odeme anahtari koddan kaldirildi (Gun 9, Lab 31).
  // Degeri artik disaridan gelir:
  //   - Kubernetes: api-gizli Secret'i icindeki PAYMENT_API_KEY
  //   - GitLab CI : korumali (protected) ve maskeli (masked) CI degiskeni
  // Deger yoksa uygulama calisir ama odeme cagrilari devre disi kalir.
  paymentApiKey: process.env.PAYMENT_API_KEY || '',

  // Gun 8 startup probe labi: acilisi yapay olarak yavaslatir.
  slowStartSeconds: intEnv('SLOW_START_SECONDS', 0),

  // Gun 9 canary ve Gun 10 olay senaryosu icin hata enjeksiyonu.
  chaos: {
    latencyMs: intEnv('CHAOS_LATENCY_MS', 0),
    errorPct: intEnv('CHAOS_ERROR_PCT', 0),
    redisTimeoutPct: intEnv('CHAOS_REDIS_TIMEOUT_PCT', 0),
    livenessFail: boolEnv('CHAOS_LIVENESS_FAIL', false)
  },

  // Gun 8 kaynak labi: bellek/CPU tuketen uc noktalari acar.
  enableDebugEndpoints: boolEnv('ENABLE_DEBUG_ENDPOINTS', false)
};

module.exports = config;
