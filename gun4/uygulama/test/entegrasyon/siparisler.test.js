const request = require('supertest');
const { uygulamaOlustur } = require('../../src/app');
const { pool, semayiKur } = require('../../src/db');

// Bu test gercek bir Postgres ister. Pipeline'da `services` altindaki
// container'a baglanir; SQL'in, semanin ve tip donusumlerinin dogrulugu
// ancak burada anlasilir.
describe('siparis kaydi (Postgres)', () => {
  const app = uygulamaOlustur();

  beforeAll(async () => {
    await semayiKur();
    await pool.query('TRUNCATE siparisler RESTART IDENTITY');
  });

  afterAll(async () => {
    await pool.end();
  });

  test('POST /siparisler kaydi yazar, GET /siparisler geri okur', async () => {
    const olustur = await request(app)
      .post('/siparisler')
      .send({ musteri: 'ACME', kalemler: [{ birimFiyat: 100, adet: 2 }] });

    expect(olustur.status).toBe(201);
    expect(Number(olustur.body.tutar)).toBe(240);

    const liste = await request(app).get('/siparisler');
    expect(liste.status).toBe(200);
    expect(liste.body).toHaveLength(1);
    expect(liste.body[0].musteri).toBe('ACME');
  });
});
