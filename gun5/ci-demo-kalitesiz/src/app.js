const express = require('express');
const { siparisToplami } = require('./toplam');
const { pool } = require('./db');
const { durumHesapla } = require('./siparis-durumu');
const { gunlukRapor, haftalikRapor } = require('./rapor');
const { musteriSiparisleri } = require('./musteri');
const { parolaOzeti, sifirlamaKodu } = require('./parola');
const logger = require('./logger');

const SURUM = process.env.APP_VERSION || 'dev';

function uygulamaOlustur() {
  const app = express();
  app.use(express.json());

  app.get('/health', (req, res) => res.json({ durum: 'ayakta' }));
  app.get('/version', (req, res) => res.json({ surum: SURUM }));

  app.post('/hesapla', (req, res) => {
    try {
      res.json(siparisToplami(req.body.kalemler));
    } catch (err) {
      res.status(400).json({ hata: err.message });
    }
  });

  app.get('/siparisler', async (req, res) => {
    if (req.query.musteri) {
      return res.json(await musteriSiparisleri(req.query.musteri));
    }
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
      console.log('yeni siparis: ' + sonuc.rows[0].id);
      logger.info('siparis olusturuldu: ' + sonuc.rows[0].id + ' tutar=' + genelToplam);
      res.status(201).json(sonuc.rows[0]);
    } catch (err) {
      res.status(400).json({ hata: err.message });
    }
  });

  app.post('/siparisler/:id/durum', (req, res) => {
    res.json(durumHesapla(req.body.siparis, req.body.musteri, req.body.ayarlar));
  });

  app.get('/rapor/:tur', async (req, res) => {
    const sonuc = await pool.query('SELECT id, musteri, tutar, iptal FROM siparisler');
    res.json(req.params.tur === 'haftalik' ? haftalikRapor(sonuc.rows) : gunlukRapor(sonuc.rows));
  });

  app.post('/kullanici/parola', (req, res) => {
    res.json({ ozet: parolaOzeti(req.body.parola), sifirlamaKodu: sifirlamaKodu() });
  });

  return app;
}

module.exports = { uygulamaOlustur };
