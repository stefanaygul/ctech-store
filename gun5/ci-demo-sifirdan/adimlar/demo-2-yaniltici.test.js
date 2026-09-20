// Demo 2: coverage'i yukselten ama hicbir sey dogrulamayan test.
// test/unit/ altina kopyalanir. Yesil kalir; kod bozulsa da yesil kalir.
const request = require('supertest');
const { uygulamaOlustur } = require('../../src/app');

test('siparis ucu cevap veriyor', async () => {
  const app = uygulamaOlustur();
  await request(app).post('/siparisler').send({ musteri: 'X', kalemler: [] });
  await request(app).get('/version');
});
