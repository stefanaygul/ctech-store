const API = '/api';

async function istek(yol, secenekler = {}) {
  const yanit = await fetch(API + yol, {
    headers: { 'Content-Type': 'application/json' },
    ...secenekler
  });
  const govde = await yanit.json().catch(() => ({}));
  return { durum: yanit.status, govde, correlationId: yanit.headers.get('X-Correlation-Id') };
}

async function surumYukle() {
  const { govde } = await istek('/version');
  document.getElementById('surum').textContent = 'v' + govde.version;
  document.getElementById('instance').textContent = 'instance: ' + govde.instance;
  document.title = govde.name + ' v' + govde.version;
}

async function urunleriYukle() {
  const { govde } = await istek('/products');
  const govdeElemani = document.querySelector('#urun-tablosu tbody');
  const secim = document.getElementById('urun');
  govdeElemani.innerHTML = '';
  secim.innerHTML = '';
  (govde.items || []).forEach((urun) => {
    const satir = document.createElement('tr');
    satir.innerHTML =
      '<td>' + urun.id + '</td><td>' + urun.name + '</td>' +
      '<td>' + urun.price.toFixed(2) + ' TL</td><td>' + urun.stock + '</td>';
    govdeElemani.appendChild(satir);

    const secenek = document.createElement('option');
    secenek.value = urun.id;
    secenek.textContent = urun.name;
    secim.appendChild(secenek);
  });
  document.getElementById('kaynak').textContent = 'kaynak: ' + (govde.source || '-');
}

document.getElementById('yenile').addEventListener('click', urunleriYukle);

document.getElementById('siparis-formu').addEventListener('submit', async (olay) => {
  olay.preventDefault();
  const sonuc = await istek('/orders', {
    method: 'POST',
    body: JSON.stringify({
      customer: document.getElementById('musteri').value,
      items: [{
        productId: Number(document.getElementById('urun').value),
        quantity: Number(document.getElementById('adet').value)
      }]
    })
  });
  document.getElementById('siparis-sonuc').textContent =
    'HTTP ' + sonuc.durum + '  correlation-id: ' + sonuc.correlationId + '\n' +
    JSON.stringify(sonuc.govde, null, 2);
  urunleriYukle();
});

surumYukle();
urunleriYukle();
