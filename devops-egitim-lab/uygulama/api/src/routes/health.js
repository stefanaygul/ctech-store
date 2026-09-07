const express = require('express');
const config = require('../config');
const db = require('../db');
const cache = require('../cache');

const router = express.Router();
const bootedAt = Date.now();

function uptimeSeconds() {
  return Math.floor((Date.now() - bootedAt) / 1000);
}

// LIVENESS: sadece surecin ayakta oldugunu soyler. Bagimliliklara bakmaz.
// Kubernetes bu uc noktayi basarisiz gorurse pod'u yeniden baslatir.
router.get('/health', (req, res) => {
  if (config.chaos.livenessFail) {
    return res.status(500).json({ status: 'DOWN', reason: 'fault injection' });
  }
  res.json({
    status: 'UP',
    version: config.version,
    instance: config.instance,
    uptime_seconds: uptimeSeconds()
  });
});

// READINESS: bagimliliklara bakar. Basarisizsa pod trafik almaz ama yeniden baslatilmaz.
router.get('/ready', async (req, res) => {
  const checks = {};

  if (config.slowStartSeconds > 0 && uptimeSeconds() < config.slowStartSeconds) {
    checks.warmup = {
      status: 'DOWN',
      remaining_seconds: config.slowStartSeconds - uptimeSeconds()
    };
  } else {
    checks.warmup = { status: 'UP' };
  }

  checks.database = await db.check();
  checks.cache = await cache.check();

  const allUp = Object.values(checks).every((check) => check.status === 'UP');
  res.status(allUp ? 200 : 503).json({
    status: allUp ? 'READY' : 'NOT_READY',
    version: config.version,
    checks
  });
});

router.get('/api/version', (req, res) => {
  res.json({
    name: config.title,
    version: config.version,
    theme: config.theme,
    instance: config.instance,
    node: process.version
  });
});

module.exports = router;
