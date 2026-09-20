// Kurumsal logger: JSON satiri basar, console'a dokunmaz.
// Kural: uygulama kodu console.* kullanmaz, bu modulu kullanir.
function yaz(seviye, mesaj, alanlar = {}) {
  process.stdout.write(JSON.stringify({ zaman: new Date().toISOString(), seviye, mesaj, ...alanlar }) + '\n');
}

module.exports = {
  info: (mesaj, alanlar) => yaz('info', mesaj, alanlar),
  warn: (mesaj, alanlar) => yaz('warn', mesaj, alanlar),
  error: (mesaj, alanlar) => yaz('error', mesaj, alanlar)
};
