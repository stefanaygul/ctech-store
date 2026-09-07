const request = require('supertest');
const { createApp } = require('../src/app');

const app = createApp();

describe('saglik uc noktalari', () => {
  test('GET /health surec ayaktaysa 200 doner', async () => {
    const res = await request(app).get('/health');
    expect(res.status).toBe(200);
    expect(res.body.status).toBe('UP');
  });

  test('GET /ready bagimliliklar yokken 503 doner', async () => {
    const res = await request(app).get('/ready');
    expect(res.status).toBe(503);
    expect(res.body.status).toBe('NOT_READY');
    expect(res.body.checks.cache.status).toBe('DOWN');
  });

  test('GET /api/version surum bilgisini doner', async () => {
    const res = await request(app).get('/api/version');
    expect(res.status).toBe(200);
    expect(res.body.version).toMatch(/^\d+\.\d+\.\d+$/);
  });

  test('her yanitta correlation id basligi bulunur', async () => {
    const res = await request(app).get('/health').set('X-Correlation-Id', 'test-corr-1');
    expect(res.headers['x-correlation-id']).toBe('test-corr-1');
  });

  test('bilinmeyen yol 404 doner', async () => {
    const res = await request(app).get('/yok-boyle-bir-yol');
    expect(res.status).toBe(404);
  });
});
