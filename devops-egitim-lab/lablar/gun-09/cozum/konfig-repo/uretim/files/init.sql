-- Ctech Store veri tabani semasi ve baslangic verisi.
-- Postgres imajinda /docker-entrypoint-initdb.d altina baglanir; ilk acilista otomatik calisir.

CREATE TABLE IF NOT EXISTS products (
  id          SERIAL PRIMARY KEY,
  name        TEXT NOT NULL UNIQUE,
  price       NUMERIC(10, 2) NOT NULL CHECK (price > 0),
  stock       INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS orders (
  id          SERIAL PRIMARY KEY,
  customer    TEXT NOT NULL,
  subtotal    NUMERIC(10, 2) NOT NULL,
  vat         NUMERIC(10, 2) NOT NULL,
  shipping    NUMERIC(10, 2) NOT NULL,
  total       NUMERIC(10, 2) NOT NULL,
  status      TEXT NOT NULL DEFAULT 'CREATED',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS order_items (
  id          SERIAL PRIMARY KEY,
  order_id    INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id  INTEGER NOT NULL REFERENCES products(id),
  quantity    INTEGER NOT NULL CHECK (quantity > 0),
  unit_price  NUMERIC(10, 2) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);

INSERT INTO products (name, price, stock) VALUES
  ('Mekanik Klavye',  1899.00, 25),
  ('Ergonomik Mouse',  749.50, 40),
  ('27 inc Monitor',  6499.00, 12),
  ('USB-C Dock',      2250.00,  8),
  ('Laptop Stand',     399.90, 60)
ON CONFLICT (name) DO NOTHING;
