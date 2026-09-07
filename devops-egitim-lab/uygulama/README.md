# Ctech Store

DevOps egitiminin ornek uygulamasi. Egitim boyunca ayni repo kullanilir.

## Servisler

| Servis | Ne yapar | Port |
|---|---|---|
| `api` | REST servisi (Node.js 20 + Express) | 3000 |
| `web` | Statik arayuz, API'yi cagirir (nginx) | 8080 |
| `postgres` | Veri tabani | 5432 |
| `redis` | Onbellek | 6379 |

## Uc noktalar

| Yontem | Yol | Aciklama |
|---|---|---|
| GET | `/health` | Liveness. Surec ayaktaysa 200. Bagimliliklara bakmaz. |
| GET | `/ready` | Readiness. Postgres ve Redis kontrol edilir. Hazir degilse 503. |
| GET | `/metrics` | Prometheus formatinda metrikler. |
| GET | `/api/version` | Surum, tema ve instance bilgisi. |
| GET | `/api/products` | Urun listesi. Once cache, sonra veri tabani. |
| GET | `/api/products/search?q=` | Urun arama. |
| POST | `/api/products` | Urun ekler. Govde: `{"name":"...","price":10,"stock":5}` |
| POST | `/api/orders` | Siparis olusturur. Govde: `{"customer":"...","items":[{"productId":1,"quantity":2}]}` |
| GET | `/api/orders/:id` | Siparis detayi. |

## Ortam degiskenleri

| Degisken | Varsayilan | Aciklama |
|---|---|---|
| `PORT` | `3000` | Dinlenen port |
| `DB_HOST` / `DB_PORT` | `localhost` / `5432` | Postgres adresi |
| `DB_NAME` / `DB_USER` / `DB_PASSWORD` | `ctech` | Postgres kimlik bilgileri |
| `REDIS_URL` | `redis://localhost:6379` | Redis adresi |
| `REDIS_COMMAND_TIMEOUT_MS` | `500` | Redis komut zaman asimi |
| `CACHE_TTL_SECONDS` | `30` | Urun listesi cache suresi |
| `LOG_LEVEL` | `info` | `debug`, `info`, `warn`, `error` |
| `SLOW_START_SECONDS` | `0` | Acilisi yavaslatir; `/ready` bu sure boyunca 503 doner |
| `CHAOS_LATENCY_MS` | `0` | Tum `/api` isteklerine gecikme ekler |
| `CHAOS_ERROR_PCT` | `0` | `/api` isteklerinin yuzde kacini 500 yapar |
| `CHAOS_REDIS_TIMEOUT_PCT` | `0` | Redis komutlarinin yuzde kacini zaman asimina dusurur |
| `CHAOS_LIVENESS_FAIL` | `false` | `/health` uc noktasini 500 yapar |
| `ENABLE_DEBUG_ENDPOINTS` | `false` | `/api/debug/leak`, `/api/debug/burn`, `/api/debug/reset` uc noktalarini acar |

## Yerelde calistirma

```bash
cd api
npm ci
npm test
npm start
```

Postgres ve Redis olmadan da acilir: `/health` 200 doner, `/ready` 503 doner.
