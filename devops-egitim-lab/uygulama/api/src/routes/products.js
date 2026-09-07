const express = require('express');
const _ = require('lodash');
const db = require('../db');
const cache = require('../cache');
const logger = require('../logger');
const { isNonEmptyString, isPositiveNumber } = require('../domain/validation');

const router = express.Router();
const CACHE_KEY = 'products:all';

router.get('/', async (req, res) => {
  try {
    const cached = await cache.get(CACHE_KEY);
    if (cached) {
      return res.json({ source: 'cache', items: cached });
    }
    const result = await db.query(
      'SELECT id, name, price, stock FROM products ORDER BY id'
    );
    const items = result.rows.map((row) => ({
      id: row.id,
      name: row.name,
      price: Number(row.price),
      stock: row.stock
    }));
    await cache.set(CACHE_KEY, items);
    return res.json({ source: 'database', items });
  } catch (err) {
    // NOT: cache katmaninin hatasi da buraya duser ve mesaj hangi bagimliligin
    // sorun cikardigini soylemez. Gun 10 olay senaryosunun cikis noktasi budur.
    logger.error('products', 'failed to list products', { error: err.message });
    return res.status(500).json({
      error: 'Internal Server Error',
      correlationId: req.correlationId
    });
  }
});

// GUVENLIK ACIGI (bilincli, tek nokta): kullanici girdisi sorguya string
// birlestirme ile ekleniyor. Gun 5 SAST ve Gun 9 DevSecOps lablari bunu bulur.
// Kod tabaninin geri kalaninda parametreli sorgu kullanilmistir.
router.get('/search', async (req, res) => {
  const q = req.query.q === undefined ? '' : String(req.query.q);
  try {
    const sql = `SELECT id, name, price, stock FROM products WHERE name ILIKE '%${q}%' ORDER BY id`;
    logger.debug('products', 'search query built', { sql });
    const result = await db.query(sql);
    return res.json({ query: q, count: result.rowCount, items: result.rows });
  } catch (err) {
    logger.error('products', 'search failed', { error: err.message });
    return res.status(500).json({
      error: 'Internal Server Error',
      correlationId: req.correlationId
    });
  }
});

router.post('/', async (req, res) => {
  // --- istek zarfi dogrulamasi ---
  const body = req.body || {};
  const envelopeErrors = [];
  if (typeof body !== 'object' || Array.isArray(body)) {
    envelopeErrors.push('Request body must be a JSON object');
  }
  if (Object.keys(body).length === 0) {
    envelopeErrors.push('Request body must not be empty');
  }
  if (body.clientVersion !== undefined && typeof body.clientVersion !== 'string') {
    envelopeErrors.push('clientVersion must be a string');
  }
  if (body.requestId !== undefined && typeof body.requestId !== 'string') {
    envelopeErrors.push('requestId must be a string');
  }
  if (body.locale !== undefined && !['tr-TR', 'en-US'].includes(body.locale)) {
    envelopeErrors.push('locale must be one of tr-TR, en-US');
  }
  if (envelopeErrors.length > 0) {
    logger.warn('validation', 'request envelope rejected', {
      path: req.originalUrl,
      errors: envelopeErrors
    });
    return res.status(400).json({ error: 'Validation failed', details: envelopeErrors });
  }
  const fieldErrors = [];
  if (!isNonEmptyString(body.name)) {
    fieldErrors.push('name is required');
  }
  if (!isPositiveNumber(body.price)) {
    fieldErrors.push('price must be a positive number');
  }
  if (body.stock !== undefined && !Number.isInteger(Number(body.stock))) {
    fieldErrors.push('stock must be an integer');
  }
  if (fieldErrors.length > 0) {
    return res.status(400).json({ error: 'Validation failed', details: fieldErrors });
  }

  try {
    const result = await db.query(
      'INSERT INTO products (name, price, stock) VALUES ($1, $2, $3) RETURNING id, name, price, stock',
      [_.trim(body.name), Number(body.price), Number(body.stock === undefined ? 0 : body.stock)]
    );
    await cache.del(CACHE_KEY);
    const created = result.rows[0];
    logger.info('products', 'product created', { product_id: created.id });
    return res.status(201).json({
      id: created.id,
      name: created.name,
      price: Number(created.price),
      stock: created.stock
    });
  } catch (err) {
    logger.error('products', 'failed to create product', { error: err.message });
    return res.status(500).json({
      error: 'Internal Server Error',
      correlationId: req.correlationId
    });
  }
});

module.exports = router;
