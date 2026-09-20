// Baglanti bilgisi kodda degil ortamda durur; ayni image hem CI'da hem
// uretimde farkli bir veritabanina baglanabilsin diye.
const { Pool } = require('pg');

const pool = new Pool({
  host: process.env.PGHOST || 'localhost',
  port: Number(process.env.PGPORT || 5432),
  user: process.env.PGUSER || 'siparis',
  password: process.env.PGPASSWORD || 'siparis',
  database: process.env.PGDATABASE || 'siparisdb',
  max: 5,
  connectionTimeoutMillis: 5000
});

async function semayiKur() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS siparisler (
      id SERIAL PRIMARY KEY,
      musteri TEXT NOT NULL,
      tutar NUMERIC(10,2) NOT NULL,
      iptal BOOLEAN NOT NULL DEFAULT false,
      olusturuldu TIMESTAMPTZ NOT NULL DEFAULT now()
    )
  `);
}

module.exports = { pool, semayiKur };
