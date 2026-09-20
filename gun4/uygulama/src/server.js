const { uygulamaOlustur } = require('./app');
const { semayiKur } = require('./db');

const PORT = Number(process.env.PORT || 3000);

async function baslat() {
  // Sema hazir degilse servis trafik almasin: yarim ayakta bir servis,
  // hic ayaga kalkmamis servisten daha kotu.
  try {
    await semayiKur();
  } catch (err) {
    console.error('veritabani hazir degil:', err.message);
    process.exit(1);
  }
  uygulamaOlustur().listen(PORT, () => console.log(`siparis-servisi :${PORT}`));
}

baslat();
