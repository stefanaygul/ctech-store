const client = require('prom-client');

const register = new client.Registry();
client.collectDefaultMetrics({ register, prefix: 'ctech_' });

const httpRequestsTotal = new client.Counter({
  name: 'ctech_http_requests_total',
  help: 'Toplam HTTP istek sayisi',
  labelNames: ['method', 'route', 'status'],
  registers: [register]
});

const httpRequestErrorsTotal = new client.Counter({
  name: 'ctech_http_request_errors_total',
  help: 'HTTP 5xx ile sonuclanan istek sayisi',
  labelNames: ['method', 'route'],
  registers: [register]
});

const httpRequestDuration = new client.Histogram({
  name: 'ctech_http_request_duration_seconds',
  help: 'HTTP istek suresi (saniye)',
  labelNames: ['method', 'route'],
  buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5],
  registers: [register]
});

const ordersCreatedTotal = new client.Counter({
  name: 'ctech_orders_created_total',
  help: 'Olusturulan siparis sayisi',
  registers: [register]
});

const cacheOperationsTotal = new client.Counter({
  name: 'ctech_cache_operations_total',
  help: 'Cache islem sayisi',
  labelNames: ['operation', 'result'],
  registers: [register]
});

const appInfo = new client.Gauge({
  name: 'ctech_app_info',
  help: 'Uygulama surum bilgisi',
  labelNames: ['version', 'theme'],
  registers: [register]
});

function routeLabel(req) {
  if (req.route && req.route.path) {
    const full = `${req.baseUrl || ''}${req.route.path}`;
    return full.length > 1 ? full.replace(/\/$/, '') : full;
  }
  return 'unmatched';
}

function metricsMiddleware(req, res, next) {
  const stopTimer = httpRequestDuration.startTimer();
  res.on('finish', () => {
    const route = routeLabel(req);
    const method = req.method;
    httpRequestsTotal.inc({ method, route, status: String(res.statusCode) });
    stopTimer({ method, route });
    if (res.statusCode >= 500) {
      httpRequestErrorsTotal.inc({ method, route });
    }
  });
  next();
}

module.exports = {
  register,
  metricsMiddleware,
  ordersCreatedTotal,
  cacheOperationsTotal,
  appInfo
};
