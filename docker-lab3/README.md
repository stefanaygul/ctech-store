# Lab 3 — Multi-stage Build & BuildKit

> İleri Docker, Compose ve Image Yönetimi — Gün 3
> Ön koşul: `export DOCKER_BUILDKIT=1` (Docker 23+ ise zaten varsayılan)

Aynı uygulamayı (`app/` — tek dosyalık Go HTTP servisi) önce **multi-stage**
ile küçültüyoruz, sonra **BuildKit**'in dört yeteneğiyle build'i hızlandırıp
güvenli hale getiriyoruz.

```
docker-lab3/
├── app/                  # ortak uygulama (Go, stdlib, bağımlılıksız)
├── 01-multistage/        # tek stage vs multi-stage vs distroless, --target
└── 02-buildkit/
    ├── 01-cache-mount/
    ├── 02-secret-mount/
    ├── 03-parallel-stages/
    └── 04-multi-arch/
```

---

## Bölüm 1 — Multi-stage

Fikir tek cümle: **build ortamı ile runtime ortamı aynı image olmak zorunda değil.**
Derleyici, kaynak kod ve toolchain build stage'inde kalır; runtime image'ına
sadece binary geçer.

| Dosya | Yaklaşım | Ölçülen boyut |
|-------|----------|---------------|
| [`Dockerfile.single`](01-multistage/Dockerfile.single) | tek stage, `golang:1.23` | **1.34 GB** |
| [`Dockerfile.multi`](01-multistage/Dockerfile.multi) | builder + `alpine` | **22.4 MB** |
| [`Dockerfile.distroless`](01-multistage/Dockerfile.distroless) | builder + distroless static | **13.2 MB** |
| [`Dockerfile.targets`](01-multistage/Dockerfile.targets) | tek dosyadan dev/test/lint/prod | — |

> Ölçüm: Docker 28, arm64 (M-serisi Mac). x86_64'te rakamlar bir miktar oynar,
> oran aynı kalır: **~60x**.

```bash
bash 01-multistage/build.sh     # üçünü build eder, boyutları tabloya döker
```

Ne kazandık:

- **Pull süresi.** 1.34 GB → 13 MB (~60x). 100 pod'luk rollout'ta 134 GB → 1.3 GB registry trafiği.
- **Saldırı yüzeyi.** Distroless'ta shell, apt, curl yok → container escape sonrası lateral movement zor.
- **Sızıntı.** Kaynak kod, `.git`, build sırasında kullanılan config'ler runtime image'ında değil.
- **Cache.** Önce `go.mod` COPY'lenip `go mod download` çalışıyor; kod değişince bağımlılıklar yeniden inmiyor.

`--target` ile tek Dockerfile CI'ın her adımını besler:

```bash
docker build --target test -f 01-multistage/Dockerfile.targets .   # CI test adımı
docker build --target dev  -f 01-multistage/Dockerfile.targets .   # lokal geliştirme
docker build               -f 01-multistage/Dockerfile.targets .   # prod (son stage)
```

### Sık yapılan hatalar

- Runtime stage'de `COPY . .` bırakmak → tüm kaynak kod prod image'ında.
- `CGO_ENABLED=0` unutmak → alpine/distroless'ta `not found` hatası (glibc yok).
- Secret'ı builder stage'inde kullanıp "nasılsa final image'a geçmiyor" sanmak →
  builder stage de bir image, cache'e ve `--cache-to` ile registry'ye gidebilir. Bkz. Bölüm 2.

---

## Bölüm 2 — BuildKit

Detaylar ve komutlar: [`02-buildkit/README.md`](02-buildkit/README.md)

| Yetenek | Ne çözüyor |
|---------|-----------|
| **Cache mount** | Katman invalidate olsa bile paketler diskten gelir, ağdan inmez |
| **Secret mount** | Token build'de kullanılır ama image geçmişinde iz bırakmaz (ARG bırakır!) |
| **Paralel stage** | Bağımsız aşamalar aynı anda derlenir; süre `sum()` değil `max()` |
| **Multi-arch** | Tek komut → tek tag altında amd64 + arm64 |

```bash
bash 02-buildkit/01-cache-mount/demo.sh       # cache'li / cache'siz süre farkı
bash 02-buildkit/02-secret-mount/leak-test.sh # ARG sızdırıyor, secret mount sızdırmıyor
bash 02-buildkit/03-parallel-stages/demo.sh   # ~15sn vs ~5sn
bash 02-buildkit/04-multi-arch/demo.sh        # buildx akışı
```

---

## 60 dakikalık akış

| Süre | Aktivite |
|------|----------|
| 0-10 | `Dockerfile.single` build → `docker images` → 900 MB şoku |
| 10-20 | Multi-stage'e çevir, distroless'a indir; `docker run ... sh` çalışmıyor |
| 20-25 | `--target` ile dev/test/prod; CI'da tek Dockerfile |
| 25-35 | Cache mount: `requirements.txt`'e paket ekle, iki yöntemi ölç |
| 35-45 | Secret mount: `leak-test.sh` — `docker history`'de token'ı canlı göster |
| 45-52 | Paralel stage: `--progress=plain` ile üç "başladı" satırı aynı anda |
| 52-60 | Multi-arch: `buildx imagetools inspect` ile tek tag / iki mimari |

## Dockerfile linter (CI'a koyun)

BuildKit'in dahili linter'ı build etmeden statik kontrol yapar:

```bash
docker build --check -f 01-multistage/Dockerfile.multi .
docker build --check -f 02-buildkit/02-secret-mount/Dockerfile.bad-arg .
# -> WARNING: SecretsUsedInArgOrEnv   (bu lab'daki kasıtlı hatayı yakalıyor)
```

## Tartışma soruları

1. Builder stage'i `--cache-to type=registry,mode=max` ile push ediyorsan, o stage'de `ARG` ile geçen token nereye gitti?
2. `--target test` build'i fail ettiğinde prod image üretilmiş olur mu? Neden?
3. Cache mount ile `--cache-from` arasındaki fark ne? Hangisi CI runner'lar arasında taşınır?
4. Distroless image'da production incident'ta debug nasıl yapılır?
