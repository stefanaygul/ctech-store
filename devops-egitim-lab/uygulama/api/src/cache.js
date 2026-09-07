const { createClient } = require('redis');
const config = require('./config');
const logger = require('./logger');
const metrics = require('./metrics');
const { shouldTimeoutRedis, sleep } = require('./chaos');

let client = null;
let connected = false;

function withTimeout(promise, timeoutMs, operation) {
  let timer;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(
      () => reject(new Error(`timeout after ${timeoutMs}ms`)),
      timeoutMs
    );
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}

async function connect() {
  client = createClient({
    url: config.redis.url,
    socket: {
      connectTimeout: 2000,
      reconnectStrategy: (retries) => Math.min(200 * retries, 2000)
    }
  });
  client.on('error', (err) => {
    connected = false;
    logger.warn('cache', 'redis client error', { error: err.message });
  });
  client.on('ready', () => {
    connected = true;
    logger.info('cache', 'connected', { url: config.redis.url });
  });
  await client.connect();
  connected = true;
}

// Chaos aktifse redis komutu gercek bir zaman asimi gibi davranir:
// once timeout suresi kadar bekler, sonra hata firlatir.
async function runCommand(operation, key, fn) {
  if (shouldTimeoutRedis()) {
    await sleep(config.redis.commandTimeoutMs + 50);
    metrics.cacheOperationsTotal.inc({ operation, result: 'timeout' });
    logger.warn('cache', `redis ${operation.toUpperCase()} timed out`, {
      key,
      timeout_ms: config.redis.commandTimeoutMs
    });
    throw new Error('timeout');
  }
  const value = await withTimeout(fn(), config.redis.commandTimeoutMs, operation);
  return value;
}

async function get(key) {
  if (!connected) {
    metrics.cacheOperationsTotal.inc({ operation: 'get', result: 'unavailable' });
    logger.debug('cache', 'skipped, client not connected', { key });
    return null;
  }
  try {
    const value = await runCommand('get', key, () => client.get(key));
    metrics.cacheOperationsTotal.inc({ operation: 'get', result: value ? 'hit' : 'miss' });
    logger.debug('cache', value ? 'cache hit' : 'cache miss', { key });
    return value ? JSON.parse(value) : null;
  } catch (err) {
    if (err.message !== 'timeout') {
      metrics.cacheOperationsTotal.inc({ operation: 'get', result: 'error' });
      logger.warn('cache', 'redis GET failed', { key, error: err.message });
    }
    throw err;
  }
}

async function set(key, value, ttlSeconds = config.redis.ttlSeconds) {
  if (!connected) {
    metrics.cacheOperationsTotal.inc({ operation: 'set', result: 'unavailable' });
    return;
  }
  try {
    await runCommand('set', key, () => client.set(key, JSON.stringify(value), { EX: ttlSeconds }));
    metrics.cacheOperationsTotal.inc({ operation: 'set', result: 'ok' });
  } catch (err) {
    if (err.message !== 'timeout') {
      metrics.cacheOperationsTotal.inc({ operation: 'set', result: 'error' });
      logger.warn('cache', 'redis SET failed', { key, error: err.message });
    }
    throw err;
  }
}

async function del(key) {
  if (!connected) return;
  try {
    await runCommand('del', key, () => client.del(key));
    metrics.cacheOperationsTotal.inc({ operation: 'del', result: 'ok' });
  } catch (err) {
    logger.warn('cache', 'redis DEL failed', { key, error: err.message });
  }
}

function isReady() {
  return connected;
}

async function check() {
  if (!client || !connected) {
    return { status: 'DOWN', error: 'not connected' };
  }
  try {
    await withTimeout(client.ping(), config.redis.commandTimeoutMs, 'ping');
    return { status: 'UP' };
  } catch (err) {
    return { status: 'DOWN', error: err.message };
  }
}

async function close() {
  if (client) {
    try {
      await client.quit();
    } catch {
      // kapanista hatayi yutmak yeterli
    }
    client = null;
    connected = false;
  }
}

module.exports = { connect, get, set, del, isReady, check, close };
