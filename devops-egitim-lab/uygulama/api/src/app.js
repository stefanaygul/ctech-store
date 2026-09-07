const express = require('express');
const config = require('./config');
const logger = require('./logger');
const metrics = require('./metrics');
const correlationMiddleware = require('./correlation');
const { chaosMiddleware } = require('./chaos');
const healthRoutes = require('./routes/health');
const productRoutes = require('./routes/products');
const orderRoutes = require('./routes/orders');
const debugRoutes = require('./routes/debug');

metrics.appInfo.set({ version: config.version, theme: config.theme }, 1);

function createApp() {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '100kb' }));
  app.use(correlationMiddleware);
  app.use(metrics.metricsMiddleware);

  app.get('/metrics', async (req, res) => {
    res.set('Content-Type', metrics.register.contentType);
    res.end(await metrics.register.metrics());
  });

  // Saglik ve surum uc noktalari hata enjeksiyonundan etkilenmez.
  app.use('/', healthRoutes);

  // Hata enjeksiyonu sadece is uc noktalarina uygulanir.
  app.use('/api', chaosMiddleware);
  app.use('/api/products', productRoutes);
  app.use('/api/orders', orderRoutes);

  if (config.enableDebugEndpoints) {
    logger.warn('app', 'debug endpoints are enabled', {});
    app.use('/api/debug', debugRoutes);
  }

  app.use((req, res) => {
    res.status(404).json({ error: 'Not Found', path: req.originalUrl });
  });

  app.use((err, req, res, next) => {
    logger.error('http', 'unhandled error', { error: err.message });
    res.status(500).json({ error: 'Internal Server Error', correlationId: req.correlationId });
  });

  return app;
}

module.exports = { createApp };
