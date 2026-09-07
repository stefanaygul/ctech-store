# Pipeline planı

Gün 4 Modül 1 labının çıktısı. Lab 3'te bu plan `.gitlab-ci.yml` haline getirildi.

## Aşamalar

| Aşama | Job | Ne yapar | Girdi | Çıktı | Süre hedefi |
|---|---|---|---|---|---|
| kur | `kur:bagimliliklar` | `npm ci` | package-lock.json | node_modules | 60 sn |
| test | `test:birim` | `npm run test:ci` | node_modules | junit + coverage | 30 sn |
| build | `build:api`, `build:web` | imaj build ve push | Dockerfile + kaynak | registry'de imaj | 120 sn |
| yayinla | `yayinla:surum-etiketi` | latest etiketi | build çıktısı | registry'de latest | 20 sn |

## Tetikleyiciler

| Olay | Hangi aşamalar çalışır |
|---|---|
| Özellik dalına push | kur, test, build |
| Merge request | kur, test, build |
| main dalına merge | kur, test, build, yayinla |
| Etiket (tag) push | tümü + sürüm etiketi |

## Aşamalar arası veri taşıma

| Ne taşınacak | Nereden nereye | Nasıl |
|---|---|---|
| node_modules | kur → test | cache (package-lock.json anahtarıyla) |
| test raporu | test → arayüz | artifact reports.junit |
| coverage | test → arayüz | artifact + coverage regex |
| imaj | build → registry | docker push |

## Başarısızlıkta ne olur

| Aşama düşerse | Sonraki aşamalar | Kim haberdar olur |
|---|---|---|
| kur | çalışmaz | commit sahibi |
| test | çalışmaz | commit sahibi, merge request yorumu |
| build | yayinla çalışmaz | commit sahibi |
| yayinla | — | commit sahibi ve operasyon |

## Fail fast sırası ve gerekçe

1. **kur** — en kısa, kurulum bozuksa gerisi anlamsız
2. **test** — en çok bilgi veren kontrol, hâlâ hızlı
3. **build** — daha uzun, testler geçmeden yapmaya değmez
4. **yayinla** — yalnızca ana dalda, en sona

`build:api` ve `build:web` birbirine bağlı değildir; `needs: []` ile
paralel çalışırlar.
