# Cache mount — paket yöneticisine göre hedef klasörler

> Referans. Kendi Dockerfile'ınıza kopyalayın; bu dosya build edilmez.
> Hepsi için dosyanın başında `# syntax=docker/dockerfile:1.7` olmalı.

| Araç | Cache hedefi | Notlar |
|------|--------------|--------|
| pip | `/root/.cache/pip` | `--no-cache-dir` bayrağını **kaldır** |
| npm | `/root/.npm` | `npm ci` ile |
| yarn | `/usr/local/share/.cache/yarn` | |
| pnpm | `/pnpm/store` | `ENV PNPM_HOME=/pnpm` |
| apt | `/var/cache/apt` + `/var/lib/apt/lists` | `docker-clean` dosyasını silmek şart |
| apk | `/var/cache/apk` | `--no-cache` yerine `apk add --cache-dir` |
| go | `/go/pkg/mod` + `/root/.cache/go-build` | ikisi birlikte |
| maven | `/root/.m2` | `sharing=locked` önerilir |
| gradle | `/root/.gradle` | |
| cargo | `/usr/local/cargo/registry` + `target/` | |
| composer | `/root/.composer/cache` | |
| nuget | `/root/.nuget/packages` | |

## apt (Debian/Ubuntu)

```dockerfile
# Debian image'ı indirilen .deb'leri otomatik siler; önce onu kapat:
RUN rm -f /etc/apt/apt.conf.d/docker-clean

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends curl ca-certificates
```

## npm

```dockerfile
COPY package*.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci --omit=dev
```

## go (module cache + build cache)

```dockerfile
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
COPY . .
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -o /out/server .
```

## maven

```dockerfile
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2,sharing=locked \
    mvn -B dependency:go-offline
COPY src ./src
RUN --mount=type=cache,target=/root/.m2,sharing=locked \
    mvn -B -o package -DskipTests
```

## sharing modları

| Mod | Davranış | Ne zaman |
|-----|----------|----------|
| `shared` (default) | Paralel build'ler cache'e aynı anda yazar | Eş zamanlı yazmaya dayanıklı araçlar (pip, npm) |
| `locked` | İkinci build birincinin bitmesini bekler | apt, maven — lock dosyası tutan araçlar |
| `private` | Her build kendi cache'ini alır | İzolasyon şartsa |

`id=` vermezsen `target` yolu id olarak kullanılır → farklı projeler aynı
cache'i paylaşır. Multi-arch build'de `id=gobuild-$TARGETARCH` gibi mimariyi
id'ye koy, yoksa cache birbirini ezer.
