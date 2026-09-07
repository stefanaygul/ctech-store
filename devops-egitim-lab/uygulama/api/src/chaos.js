const config = require('./config');
const logger = require('./logger');

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

// Tum isteklere yapay gecikme ekler (CHAOS_LATENCY_MS).
async function applyLatency() {
  if (config.chaos.latencyMs > 0) {
    await sleep(config.chaos.latencyMs);
  }
}

// Isteklerin belirli bir yuzdesini 500 ile dondurur (CHAOS_ERROR_PCT).
function shouldFailRequest() {
  if (config.chaos.errorPct <= 0) return false;
  return Math.random() * 100 < config.chaos.errorPct;
}

// Redis komutlarinin belirli bir yuzdesini zaman asimina dusurur (CHAOS_REDIS_TIMEOUT_PCT).
// Gun 10 olay senaryosunun tetikleyicisi budur.
function shouldTimeoutRedis() {
  if (config.chaos.redisTimeoutPct <= 0) return false;
  return Math.random() * 100 < config.chaos.redisTimeoutPct;
}

function chaosMiddleware(req, res, next) {
  applyLatency()
    .then(() => {
      if (shouldFailRequest()) {
        logger.error('chaos', 'request failed by fault injection', { path: req.originalUrl });
        res.status(500).json({ error: 'Internal Server Error', correlationId: req.correlationId });
        return;
      }
      next();
    })
    .catch(next);
}

module.exports = { chaosMiddleware, shouldTimeoutRedis, sleep };
