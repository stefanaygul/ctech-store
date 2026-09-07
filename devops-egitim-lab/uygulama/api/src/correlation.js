const { randomUUID } = require('node:crypto');
const logger = require('./logger');

const HEADER = 'x-correlation-id';

// Gelen istekte correlation id yoksa uretir, varsa aynen tasir.
// Yanit basligina da koyar; boylece web katmani ve kullanici ayni kimligi gorur.
module.exports = function correlationMiddleware(req, res, next) {
  const incoming = req.headers[HEADER];
  const correlationId = typeof incoming === 'string' && incoming.trim() !== ''
    ? incoming.trim().slice(0, 64)
    : randomUUID();

  req.correlationId = correlationId;
  res.setHeader('X-Correlation-Id', correlationId);

  logger.runWithCorrelationId(correlationId, () => {
    const startedAt = process.hrtime.bigint();
    res.on('finish', () => {
      const durationMs = Number(process.hrtime.bigint() - startedAt) / 1e6;
      logger.info('http', 'request completed', {
        method: req.method,
        path: req.originalUrl,
        status: res.statusCode,
        duration_ms: Math.round(durationMs * 100) / 100
      });
    });
    next();
  });
};
