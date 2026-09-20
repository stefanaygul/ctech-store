const { uygulamaOlustur } = require('./app');
const { semayiKur } = require('./db');
const logger = require('./logger');

const PORT = Number(process.env.PORT || 3000);

async function baslat() {
  try {
    await semayiKur();
  } catch (err) {
    logger.error('veritabani hazir degil', { hata: err.message });
    process.exit(1);
  }
  uygulamaOlustur().listen(PORT, () => logger.info('siparis-servisi ayakta', { port: PORT }));
}

baslat();
