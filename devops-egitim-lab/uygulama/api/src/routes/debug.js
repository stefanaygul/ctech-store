const express = require('express');
const logger = require('../logger');

const router = express.Router();

// Gun 8 kaynak labi icin. Sadece ENABLE_DEBUG_ENDPOINTS=true iken monte edilir.
// Ayrilan bellek bilerek serbest birakilmaz; amac limiti asip OOMKilled uretmek.
const ballast = [];

router.post('/leak', (req, res) => {
  const requested = Number(req.query.mb === undefined ? 32 : req.query.mb);
  const megabytes = Number.isFinite(requested) ? Math.min(Math.max(requested, 1), 2048) : 32;
  ballast.push(Buffer.alloc(megabytes * 1024 * 1024, 1));
  const usage = process.memoryUsage();
  logger.warn('debug', 'memory allocated on purpose', { requested_mb: megabytes });
  res.json({
    allocated_mb: megabytes,
    blocks: ballast.length,
    rss_mb: Math.round(usage.rss / 1024 / 1024),
    heap_used_mb: Math.round(usage.heapUsed / 1024 / 1024)
  });
});

router.post('/burn', async (req, res) => {
  const requested = Number(req.query.ms === undefined ? 1000 : req.query.ms);
  const durationMs = Number.isFinite(requested) ? Math.min(Math.max(requested, 10), 30000) : 1000;
  const until = Date.now() + durationMs;
  let iterations = 0;
  // CPU'yu 20 ms'lik dilimler halinde yakar ve aralarda event loop'a sira verir.
  // Boylece yuk altinda /health ve /ready probe'lari yanit vermeye devam eder.
  while (Date.now() < until) {
    const sliceEnd = Math.min(Date.now() + 20, until);
    while (Date.now() < sliceEnd) {
      Math.sqrt(iterations++);
    }
    await new Promise((resolve) => setImmediate(resolve));
  }
  logger.warn('debug', 'cpu burned on purpose', { duration_ms: durationMs });
  res.json({ duration_ms: durationMs, iterations });
});

router.post('/reset', (req, res) => {
  const released = ballast.length;
  ballast.length = 0;
  res.json({ released_blocks: released });
});

module.exports = router;
