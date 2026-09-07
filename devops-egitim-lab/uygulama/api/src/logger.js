const { AsyncLocalStorage } = require('node:async_hooks');

const storage = new AsyncLocalStorage();

const LEVELS = { debug: 10, info: 20, warn: 30, error: 40 };
const threshold = LEVELS[(process.env.LOG_LEVEL || 'info').toLowerCase()] || LEVELS.info;

// Istek boyunca gecerli correlation id'yi tasir.
function runWithCorrelationId(correlationId, fn) {
  return storage.run({ correlationId }, fn);
}

function currentCorrelationId() {
  const store = storage.getStore();
  return (store && store.correlationId) || '-';
}

function write(level, component, message, extra = {}) {
  if (LEVELS[level] < threshold) return;
  const line = {
    ts: new Date().toISOString(),
    level,
    component,
    correlation_id: currentCorrelationId(),
    message,
    ...extra
  };
  process.stdout.write(JSON.stringify(line) + '\n');
}

module.exports = {
  runWithCorrelationId,
  currentCorrelationId,
  debug: (component, message, extra) => write('debug', component, message, extra),
  info: (component, message, extra) => write('info', component, message, extra),
  warn: (component, message, extra) => write('warn', component, message, extra),
  error: (component, message, extra) => write('error', component, message, extra)
};
