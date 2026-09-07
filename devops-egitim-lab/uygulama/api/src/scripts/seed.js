const db = require('../db');
const logger = require('../logger');

const PRODUCTS = [
  { name: 'Mekanik Klavye', price: 1899.0, stock: 25 },
  { name: 'Ergonomik Mouse', price: 749.5, stock: 40 },
  { name: '27 inc Monitor', price: 6499.0, stock: 12 },
  { name: 'USB-C Dock', price: 2250.0, stock: 8 },
  { name: 'Laptop Stand', price: 399.9, stock: 60 }
];

async function main() {
  for (const product of PRODUCTS) {
    await db.query(
      `INSERT INTO products (name, price, stock) VALUES ($1, $2, $3)
       ON CONFLICT (name) DO UPDATE SET price = EXCLUDED.price, stock = EXCLUDED.stock`,
      [product.name, product.price, product.stock]
    );
  }
  logger.info('seed', 'seed data applied', { count: PRODUCTS.length });
  await db.close();
}

main().catch((err) => {
  logger.error('seed', 'seed failed', { error: err.message });
  process.exit(1);
});
