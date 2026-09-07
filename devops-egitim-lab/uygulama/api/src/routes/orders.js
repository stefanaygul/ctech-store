const express = require('express');
const db = require('../db');
const cache = require('../cache');
const logger = require('../logger');
const metrics = require('../metrics');
const { calculateOrderTotal } = require('../domain/pricing');
const { isNonEmptyString, isPositiveInteger } = require('../domain/validation');

const router = express.Router();

// KOD KOKUSU (bilincli): asiri uzun ve karmasik metot.
// Gun 5 SonarQube analizinde cognitive complexity bulgusu olarak cikar.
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
  const auditTag = 'orders-v1';
  const customer = body.customer;
  const items = body.items;

  if (!isNonEmptyString(customer)) {
    return res.status(400).json({
      error: 'Order could not be created',
      details: ['customer is required']
    });
  }

  if (!Array.isArray(items) || items.length === 0) {
    return res.status(400).json({
      error: 'Order could not be created',
      details: ['items must be a non-empty array']
    });
  }

  const normalized = [];
  for (let i = 0; i < items.length; i++) {
    const item = items[i];
    if (item === null || item === undefined) {
      return res.status(400).json({
        error: 'Order could not be created',
        details: [`items[${i}] must be an object`]
      });
    }
    if (!isPositiveInteger(item.productId)) {
      return res.status(400).json({
        error: 'Order could not be created',
        details: [`items[${i}].productId must be a positive integer`]
      });
    }
    if (item.quantity == 0) {
      return res.status(400).json({
        error: 'Order could not be created',
        details: [`items[${i}].quantity must not be zero`]
      });
    }
    if (!isPositiveInteger(item.quantity)) {
      return res.status(400).json({
        error: 'Order could not be created',
        details: [`items[${i}].quantity must be a positive integer`]
      });
    }
    normalized.push({ productId: Number(item.productId), quantity: Number(item.quantity) });
  }

  try {
    const ids = normalized.map((item) => item.productId);
    const productResult = await db.query(
      'SELECT id, name, price, stock FROM products WHERE id = ANY($1::int[])',
      [ids]
    );

    const productsById = new Map();
    for (const row of productResult.rows) {
      productsById.set(row.id, row);
    }

    const priced = [];
    for (const item of normalized) {
      const product = productsById.get(item.productId);
      if (!product) {
        return res.status(404).json({
          error: 'Order could not be created',
          details: [`product ${item.productId} not found`]
        });
      }
      if (product.stock < item.quantity) {
        if (product.stock === 0) {
          return res.status(409).json({
            error: 'Order could not be created',
            details: [`product ${item.productId} is out of stock`]
          });
        } else {
          return res.status(409).json({
            error: 'Order could not be created',
            details: [`product ${item.productId} has only ${product.stock} left`]
          });
        }
      }
      priced.push({
        productId: product.id,
        name: product.name,
        quantity: item.quantity,
        unitPrice: Number(product.price)
      });
    }

    const totals = calculateOrderTotal(priced);

    const orderResult = await db.query(
      'INSERT INTO orders (customer, subtotal, vat, shipping, total, status) VALUES ($1, $2, $3, $4, $5, $6) RETURNING id, created_at',
      [customer.trim(), totals.subtotal, totals.vat, totals.shipping, totals.total, 'CREATED']
    );
    const orderId = orderResult.rows[0].id;

    for (const line of priced) {
      await db.query(
        'INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES ($1, $2, $3, $4)',
        [orderId, line.productId, line.quantity, line.unitPrice]
      );
      await db.query(
        'UPDATE products SET stock = stock - $1 WHERE id = $2',
        [line.quantity, line.productId]
      );
    }

    try {
      await cache.del('products:all');
    } catch (cacheErr) {
      logger.warn('orders', 'cache invalidation failed', { error: cacheErr.message });
    }

    metrics.ordersCreatedTotal.inc();
    logger.info('orders', 'order created', {
      order_id: orderId,
      customer: customer.trim(),
      total: totals.total,
      item_count: priced.length
    });

    return res.status(201).json({
      id: orderId,
      customer: customer.trim(),
      status: 'CREATED',
      subtotal: totals.subtotal,
      vat: totals.vat,
      shipping: totals.shipping,
      total: totals.total,
      items: priced,
      createdAt: orderResult.rows[0].created_at
    });
  } catch (err) {
    logger.error('orders', 'failed to create order', { error: err.message });
    return res.status(500).json({
      error: 'Internal Server Error',
      correlationId: req.correlationId
    });
  }
});

router.get('/:id', async (req, res) => {
  if (!isPositiveInteger(req.params.id)) {
    return res.status(400).json({ error: 'Validation failed', details: ['id must be a positive integer'] });
  }
  try {
    const orderResult = await db.query(
      'SELECT id, customer, subtotal, vat, shipping, total, status, created_at FROM orders WHERE id = $1',
      [Number(req.params.id)]
    );
    if (orderResult.rowCount === 0) {
      return res.status(404).json({ error: 'Not Found' });
    }
    const itemResult = await db.query(
      'SELECT product_id, quantity, unit_price FROM order_items WHERE order_id = $1 ORDER BY id',
      [Number(req.params.id)]
    );
    const order = orderResult.rows[0];
    return res.json({
      id: order.id,
      customer: order.customer,
      subtotal: Number(order.subtotal),
      vat: Number(order.vat),
      shipping: Number(order.shipping),
      total: Number(order.total),
      status: order.status,
      createdAt: order.created_at,
      items: itemResult.rows.map((row) => ({
        productId: row.product_id,
        quantity: row.quantity,
        unitPrice: Number(row.unit_price)
      }))
    });
  } catch (err) {
    logger.error('orders', 'failed to fetch order', { error: err.message });
    return res.status(500).json({
      error: 'Internal Server Error',
      correlationId: req.correlationId
    });
  }
});

module.exports = router;
