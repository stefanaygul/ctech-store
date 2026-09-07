# Gün 2 · Modül 4 — Dockerfile best practice
## Lab: Refactor ve öncesi/sonrası ölçüm

**Süre:** 35 dk · **Ön koşul:** Lab 3

### Modülden hatırlayın

- Container varsayılan olarak root ile çalışır. Container içindeki root,
  bind mount ile host dosyalarına root olarak erişir.
- `USER` satırı tüm `COPY` ve `RUN` işlemlerinden **sonra** gelmelidir.
- Her `RUN` bir katman üretir. Ayrı katmanlarda silinen dosya alt katmanda kalır
  (Lab 1, demo 02).
- `HEALTHCHECK` Docker'a container'ın sağlıklı olup olmadığını söyler.
  `start-period` yavaş açılan uygulamalar içindir.
- OCI etiketleri imajın hangi commit'ten geldiğini söyler; denetimde ilk bakılan yerdir.
- **Aynı imaj her ortamda çalışmalıdır.** Ortam farkı ortam değişkeniyle verilir.

### Ne yapacaksınız

Lab 3'te yazdığınız Dockerfile'ı üretim kalitesine taşıyacaksınız.
Her adımdan sonra **ölçüm yapacaksınız**; "daha iyi oldu" demek yetmez.

Ölçüm tablosu: `~/lab/lablar/gun-02/olcum-tablosu.md`

### Başlamadan önce

```bash
cd ~/ctech-store
docker images ctech-api:v1 --format '{{.Size}}'
ls -a api | grep -i docker
```

### Adımlar

#### 1. Başlangıç ölçümünü alın (5 dk)

```bash
docker images ctech-api:v1 --format '{{.Size}}'
docker history ctech-api:v1 --format '{{.CreatedBy}}' | wc -l
docker run --rm --entrypoint sh ctech-api:v1 -c 'id'
du -sh api
```

Dört değeri ölçüm tablosunun **v1** sütununa yazın.

#### 2. Build bağlamını küçültün (7 dk)

`api/.dockerignore` dosyasını **kendiniz yazın**. Soru: imajın çalışması için
gerekmeyen ne var?

`ls -a api` çıktısına bakın. Şunlar imaja girmemeli: bağımlılık dizini,
test dosyaları, kapsam raporları, git verisi, markdown dosyaları.

Ölçün:

```bash
docker build -t ctech-api:v2 api 2>&1 | head -3
```

İlk satırdaki `transferring context` değerini tabloya yazın.

#### 3. Üretim dışı bağımlılıkları çıkarın (3 dk)

`npm ci` komutuna uygun bayrağı ekleyin. `package.json` içindeki
`devDependencies` bölümüne bakıp ne olması gerektiğine karar verin.

Ölçün ve tabloya yazın.

#### 4. Root olmayan kullanıcı ekleyin (7 dk)

Önce riski görün:

```bash
docker run --rm -v /etc:/hedef alpine:3.20 sh -c 'ls -l /hedef/shadow'
docker run --rm --user 1000 -v /etc:/hedef alpine:3.20 sh -c 'cat /hedef/shadow' 2>&1 | head -1
```

Birinci komut dosyayı okuyabilir, ikincisi okuyamaz.

Kullanıcıyı ekleyin. Temel imajınız Debian tabanlıysa `groupadd`/`useradd`,
Alpine tabanlıysa `addgroup -S`/`adduser -S`.

Kanıtlayın:

```bash
docker build -t ctech-api:v2 api
docker run --rm --entrypoint sh ctech-api:v2 -c 'id'
```

`uid=0(root)` görmemelisiniz.

Uygulamanın hâlâ çalıştığını doğrulayın:

```bash
docker rm -f ctech-api 2>/dev/null
docker run -d --name ctech-api -p 3000:3000 ctech-api:v2
sleep 3
curl -s localhost:3000/health; echo
docker rm -f ctech-api
```

#### 5. HEALTHCHECK ekleyin (7 dk)

Alpine kullanıyorsanız `curl` yoktur. Yeni bağımlılık eklemek yerine
elinizdeki çalışma zamanını kullanın:

```dockerfile
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://127.0.0.1:3000/health', \
      r => process.exit(r.statusCode === 200 ? 0 : 1)) \
      .on('error', () => process.exit(1))"
```

Çalıştığını gözleyin:

```bash
docker build -t ctech-api:v2 api
docker run -d --name ctech-api ctech-api:v2
sleep 15
docker ps --filter name=ctech-api --format '{{.Status}}'
```

`Up 15 seconds (healthy)` görmelisiniz.

Şimdi **bozun**: HEALTHCHECK içindeki portu 3999 yapıp yeniden build edin,
bir dakika bekleyin. Durum ne oldu? Çalışma kâğıdına yazın, sonra düzeltin.

```bash
docker inspect -f '{{json .State.Health}}' ctech-api | python3 -m json.tool | head -12
docker rm -f ctech-api
```

#### 6. OCI etiketleri ekleyin (3 dk)

En az üç etiket: `title`, `source`, `revision`.

```dockerfile
ARG GIT_SHA=bilinmiyor
LABEL org.opencontainers.image.title="Ctech Store API" \
      org.opencontainers.image.source="http://gitlab.egitim.local/egitim/<KATILIMCI>-ctech-store" \
      org.opencontainers.image.revision="${GIT_SHA}"
```

```bash
docker build -t ctech-api:v2 --build-arg GIT_SHA=$(git rev-parse --short HEAD) api
docker inspect ctech-api:v2 -f '{{json .Config.Labels}}' | python3 -m json.tool
```

#### 7. Tabloyu tamamlayın ve yorumlayın (3 dk)

| Ölçü | v1 | v2 |
|---|---|---|
| İmaj boyutu | | |
| Katman sayısı | | |
| Build bağlamı | | |
| Çalışan kullanıcı | | |
| Sağlık durumu | | |

Referans ölçüm (`node:20.11-bullseye` tabanı, arm64):

| Ölçü | v1 | v2 |
|---|---|---|
| İmaj boyutu | 1,44 GB | 1,46 GB |
| Çalışan kullanıcı | root (uid 0) | app (uid 999) |

**Boyut düşmedi, hatta arttı.** Bu beklenen sonuçtur ve bu labın en önemli
çıktısıdır: 1,4 GB'ın neredeyse tamamı temel imajdan geliyor. Kullanıcı
katmanı boyut ekler.

Bu labın kazancı başka yerde: üretim imajında test paketi yok, uygulama root
ile çalışmıyor, sağlık durumu görünür, imaj hangi commit'ten geldiğini söylüyor.

**Boyut sorunu temel imaj değişmeden çözülmez.** Yarın Modül 1'de multi-stage
build ile 1,46 GB'dan 218 MB'a ineceğiz.

```bash
git add api/Dockerfile api/.dockerignore
git commit -m "build: dockerignore, uretim bagimliliklari, root olmayan kullanici, healthcheck"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-02/dogrula.sh
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `useradd: command not found` | Alpine tabanı | `addgroup -S app && adduser -S -G app app` |
| `USER` sonrası "permission denied" | `chown` yapılmadı | `chown -R app:app /app` satırını `USER`'dan önce |
| `.dockerignore` etkisiz | Dosya yanlış dizinde | `api/.dockerignore` olmalı |
| Durum `unhealthy` | HEALTHCHECK yanlış port veya yol | `docker inspect -f '{{json .State.Health}}'` |
| Durum `starting` kalıyor | `start-period` çok uzun | Değeri düşürün |
| `--build-arg` değeri boş | `ARG` tanımı yok | Dockerfile'a `ARG GIT_SHA` satırını ekleyin |
| Boyut düşmedi | Beklenen davranış | Adım 7'yi okuyun |

### Bitirdiyseniz

- `docker history --no-trunc ctech-api:v2` ile katmanlara bakın.
  `ARG` ile geçirdiğiniz değer görünüyor mu? Sır geçirmek için neden uygun değil?
- `trivy image ctech-api:v2` çalıştırın. Kaç bulgu var?
  Yarın bu sayıyı düşüreceğiz.
- `HEALTHCHECK NONE` yazarak temel imajdan gelen sağlık kontrolünü iptal edin.
  Bu ne zaman gerekir?
- İmaja `ENV DB_HOST=uretim-db` ekleyin ve neden yanlış olduğunu bir cümleyle
  yazın. Aynı imajı hazırlık ve üretim ortamında çalıştırmak neden önemli?
