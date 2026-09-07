const { Pool } = require('pg');
const config = require('./config');
const logger = require('./logger');

let pool = null;
let ready = false;

function getPool() {
  if (pool) return pool;
  pool = new Pool({
    host: config.db.host,
    port: config.db.port,
    database: config.db.database,
    user: config.db.user,
    password: config.db.password,
    max: config.db.poolMax,
    connectionTimeoutMillis: config.db.connectionTimeoutMillis,
    idleTimeoutMillis: 10000
  });
  pool.on('error', (err) => {
    ready = false;
    logger.error('db', 'idle client error', { error: err.message });
  });
  return pool;
}

async function connect() {
  await getPool().query('SELECT 1');
  ready = true;
  logger.info('db', 'connected', { host: config.db.host, database: config.db.database });
}

async function query(text, params) {
  const startedAt = process.hrtime.bigint();
  try {
    const result = await getPool().query(text, params);
    const durationMs = Number(process.hrtime.bigint() - startedAt) / 1e6;
    logger.debug('db', 'query executed', {
      duration_ms: Math.round(durationMs * 100) / 100,
      rows: result.rowCount
    });
    ready = true;
    return result;
  } catch (err) {
    logger.error('db', 'query failed', { error: err.message });
    throw err;
  }
}

function isReady() {
  return ready;
}

async function check() {
  try {
    await getPool().query('SELECT 1');
    ready = true;
    return { status: 'UP' };
  } catch (err) {
    ready = false;
    return { status: 'DOWN', error: err.message };
  }
}

async function close() {
  if (pool) {
    await pool.end();
    pool = null;
    ready = false;
  }
}

module.exports = { connect, query, isReady, check, close };
