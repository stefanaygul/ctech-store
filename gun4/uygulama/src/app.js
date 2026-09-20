const express = require('express');
const { siparisToplami } = require('./toplam');
const { pool } = require('./db');

const SURUM = process.env.APP_VERSION || 'dev';
const COMMIT = process.env.GIT_COMMIT || 'none';

function uygulamaOlustur() {
  const app = express();
  app.use(express.json());

  // Healthcheck DB'ye dokunmaz: container "ayakta mi" sorusuyla
  // "bagimliliklari saglikli mi" sorusu ayri sorular.
  app.get('/health', (req, res) => res.json({ durum: 'ayakta' }));

  app.get('/version', (req, res) => res.json({ surum: SURUM, commit: COMMIT }));

  app.post('/hesapla', (req, res) => {
    try {
      res.json(siparisToplami(req.body.kalemler));
    } catch (err) {
      res.status(400).json({ hata: err.message });
    }
  });

  app.get('/siparisler', async (req, res) => {
    const sonuc = await pool.query('SELECT id, musteri, tutar FROM siparisler ORDER BY id');
    res.json(sonuc.rows);
  });

  app.post('/siparisler', async (req, res) => {
    const { musteri, kalemler } = req.body;
    try {
      const { genelToplam } = siparisToplami(kalemler);
      const sonuc = await pool.query(
        'INSERT INTO siparisler (musteri, tutar) VALUES ($1, $2) RETURNING id, musteri, tutar',
        [musteri, genelToplam]
      );
      res.status(201).json(sonuc.rows[0]);
    } catch (err) {
      res.status(400).json({ hata: err.message });
    }
  });

  return app;
}

module.exports = { uygulamaOlustur };
