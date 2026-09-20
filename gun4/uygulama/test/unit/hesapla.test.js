const request = require('supertest');
const { uygulamaOlustur } = require('../../src/app');

// DB'ye dokunmayan uc noktalar unit seviyesinde test edilebilir;
// bu testin Postgres beklememesinin sebebi bu.
describe('HTTP uc noktalari', () => {
  const app = uygulamaOlustur();

  test('GET /health ayakta doner', async () => {
    const res = await request(app).get('/health');
    expect(res.status).toBe(200);
    expect(res.body.durum).toBe('ayakta');
  });

  test('POST /hesapla gecersiz gövde icin 400 doner', async () => {
    const res = await request(app).post('/hesapla').send({ kalemler: [] });
    expect(res.status).toBe(400);
  });
});
