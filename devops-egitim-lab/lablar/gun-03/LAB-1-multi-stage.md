# Gün 3 · Modül 1 — Multi-stage build ve image optimizasyonu
## Lab: Mevcut Dockerfile'ın multi-stage yapıya dönüştürülmesi

**Süre:** 40 dk · **Ön koşul:** Gün 2 Lab 4
**Hedef:** İmaj boyutunu **300 MB'ın altına** indirin.

### Modülden hatırlayın

- Multi-stage build, build zamanı ihtiyaçlarını çalışma zamanı imajından ayırır.
  Derleyiciler, test araçları ve ara ürünler son imaja girmez.
- `COPY --from=<asama>` yalnızca sonucu taşır. Ara katmanlar son imajda yoktur.
- Temel imaj seçimi boyutun tamamına yakınını belirler:
  `bookworm` ~1,1 GB, `slim` ~220 MB, `alpine` ~130 MB, `distroless` ~110 MB.
- Alpine musl libc kullanır. Yerel eklenti derleyen paketler sorun çıkarabilir.
- Distroless'ta kabuk yoktur; `docker exec ... sh` çalışmaz, teşhis zorlaşır.

### Ne yapacaksınız

Dün imajı 1,46 GB'ta bıraktınız ve boyutun temel imajdan geldiğini gördünüz.
Bugün iki aşamalı bir Dockerfile yazıp alpine tabanına geçeceksiniz.

### Başlamadan önce

```bash
cd ~/ctech-store
docker build -t ctech-api:v2 api
docker images ctech-api:v2 --format 'baslangic: {{.Size}}'
```

Örnek çıktı:

```
baslangic: 1.46GB
```

### Adımlar

#### 1. Boyutun nereden geldiğini kanıtlayın (5 dk)

```bash
docker history ctech-api:v2 --format '{{.Size}}\t{{.CreatedBy}}' | head -6
docker images node --format '{{.Tag}}\t{{.Size}}' | sort
```

En büyük satır temel imajın kendisidir. Kendi kodunuz ve `node_modules`
toplamda 100 MB bile değil.

Çalışma kâğıdına yazın: en büyük katman kaç MB, toplam boyutun yüzde kaçı?

#### 2. Multi-stage yapıyı kendiniz kurun (15 dk)

`api/Dockerfile` dosyasını iki aşamalı hale getirin. Aşağıdaki iskeleti
tamamlayın; boşlukları kendiniz doldurun.

```dockerfile
# --- 1. asama: bagimliliklar ---
FROM node:20-alpine AS deps

WORKDIR /app
COPY package.json package-lock.json ./
RUN ______________________________

# --- 2. asama: calisma zamani ---
FROM node:20-alpine

ENV NODE_ENV=production
WORKDIR /app

RUN ______________________________          # alpine'da kullanici olusturma

COPY --from=____ --chown=app:app /app/node_modules ./node_modules
COPY --chown=app:app package.json ./
COPY --chown=app:app src ./src

USER ____

EXPOSE 3000

CMD ______________________________
```

Dikkat edilecek noktalar:

- `AS deps` birinci aşamaya isim verir; `COPY --from=deps` onu kullanır.
- Alpine'da `groupadd`/`useradd` yoktur. `addgroup -S` ve `adduser -S` kullanılır.
- `--chown` ile kopyalama, ayrı bir `chown` katmanından tasarruf ettirir.
- Dün eklediğiniz `HEALTHCHECK` ve `LABEL` satırlarını taşımayı unutmayın.

#### 3. Build edin ve ölçün (5 dk)

```bash
docker build -t ctech-api:v3 api
docker images ctech-api --format '{{.Tag}}\t{{.Size}}'
```

Referans ölçüm:

```
v3	218MB
v2	1.46GB
v1	1.44GB
```

Hedefe ulaştınız mı? 300 MB'ın altında olmalı.

Ölçüm tablosunun **v3** sütununu doldurun.

#### 4. Çalıştığını doğrulayın (5 dk)

Küçültme çalışmayı bozmamalı.

```bash
docker rm -f ctech-api 2>/dev/null
docker run -d --name ctech-api -p 3000:3000 ctech-api:v3
sleep 3
curl -s localhost:3000/health; echo
docker run --rm --entrypoint sh ctech-api:v3 -c 'id'
docker ps --filter name=ctech-api --format '{{.Status}}'
docker rm -f ctech-api
```

Gerçek çıktı:

```
{"status":"UP","version":"2.0.0","instance":"...","uptime_seconds":3}
uid=100(app) gid=101(app) groups=101(app)
Up 3 seconds (health: starting)
```

#### 5. Ara aşamanın son imajda olmadığını kanıtlayın (5 dk)

Birinci aşamaya bilerek bir dosya bırakın:

```bash
docker build --target deps -t ctech-deps api
docker run --rm ctech-deps sh -c 'ls /app; du -sh /app/node_modules'
docker run --rm ctech-api:v3 sh -c 'ls /app'
```

`--target deps` yalnızca birinci aşamayı build eder. İki çıktıyı karşılaştırın:
birinci aşamada `package-lock.json` var, son imajda yok.

Bu, Gün 2'de öğrendiğiniz katman kuralının çözümüdür: bir dosyayı son imaja
sokmamanın yolu onu **hiç kopyalamamak** ya da **ayrı bir aşamada bırakmak**tır.

#### 6. Build süresini ölçün (5 dk)

```bash
time docker build --no-cache -t ctech-api:v3 api
touch api/src/index.js
time docker build -t ctech-api:v3 api
```

İki süreyi ölçüm tablosuna yazın. İkinci build'de `npm ci` katmanı
`CACHED` olmalı.

```bash
git add api/Dockerfile
git commit -m "build: multi-stage build, alpine tabani"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-03/dogrula.sh 1
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `groupadd: not found` | Alpine'da bu komut yok | `addgroup -S app && adduser -S -G app app` |
| `COPY --from=deps` "not found" | Aşama adı yanlış | Birinci aşamada `AS deps` yazdığınızdan emin olun |
| Container açılıp hemen kapanıyor | `node_modules` kopyalanmadı | `COPY --from=deps /app/node_modules ./node_modules` |
| `permission denied` çalışma anında | `USER` satırı kopyalardan önce | `USER` tüm `COPY`'lerden sonra olmalı |
| Boyut hâlâ 1 GB üzerinde | İkinci `FROM` hâlâ bullseye | İki `FROM` satırını da kontrol edin |
| `HEALTHCHECK` kayboldu | Yeni Dockerfile'a taşınmadı | Dün eklediğiniz satırları geri koyun |

### Bitirdiyseniz

- `docker image inspect ctech-api:v3 --format '{{len .RootFS.Layers}}'` ile
  katman sayısını v2 ile karşılaştırın.
- `gcr.io/distroless/nodejs20-debian12` ile deneyin. Boyut ne oldu?
  `docker exec ... sh` neden çalışmıyor, bu ne zaman sorun olur?
- BuildKit cache mount deneyin:
  ```dockerfile
  RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev
  ```
  `--no-cache` ile iki kez build edip süreyi karşılaştırın.
- `docker build --target deps` çıktısını CI'da nasıl kullanırsınız?
  (İpucu: test aşaması bağımlılıkları yeniden kurmadan çalışabilir.)
