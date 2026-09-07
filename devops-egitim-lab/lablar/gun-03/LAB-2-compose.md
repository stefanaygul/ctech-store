# Gün 3 · Modül 2 — Docker Compose ile çok servisli uygulama
## Lab: Dört servisi tek komutla ayağa kaldırma

**Süre:** 40 dk · **Ön koşul:** Lab 1

### Modülden hatırlayın

- Compose dosyası dört ana bölümden oluşur: `services`, `networks`, `volumes`,
  ve her serviste `healthcheck`.
- Compose her projeye **kendi user-defined ağını** kurar. Servis adları DNS
  adıdır; bu yüzden `DB_HOST: postgres` çalışır (Gün 2 Lab 2).
- `depends_on` tek başına yalnızca başlatma sırasını verir.
  `condition: service_healthy` eklenmezse bağımlılığın hazır olmasını beklemez.
- Compose üretim orkestratörü değildir: tek düğüm, self-healing yok,
  ölçekleme yok. Kubernetes'e geçişin gerekçesi bu üç eksiktir.

### Ne yapacaksınız

API, arayüz, veritabanı ve cache servislerinden oluşan uygulamayı tek komutla
ayağa kaldıracaksınız. Bugüne kadar uygulama bağımlılıksız çalışıyordu ve
`/ready` 503 dönüyordu. Bu labdan sonra `/ready` 200 dönecek.

Sonunda Compose'un sınırlarını **ölçerek** göreceksiniz.

### Başlamadan önce

```bash
cd ~/ctech-store
docker images ctech-api:v3 --format '{{.Size}}'
docker ps -a --format '{{.Names}}' | head
ls db/init.sql web/Dockerfile
```

Kalan container varsa temizleyin: `docker rm -f ctech-api demo-db 2>/dev/null`

### Adımlar

#### 1. Compose dosyasını yazın (15 dk)

Depo kökünde `docker-compose.yml` oluşturun. Dört servis tanımlayacaksınız.

**postgres** için gereken parçalar:
- imaj `postgres:16-alpine`
- üç ortam değişkeni: `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` (hepsi `ctech`)
- iki volume: named volume `pgdata` veri dizinine, `./db/init.sql` dosyası
  `/docker-entrypoint-initdb.d/init.sql` yoluna salt okunur
- healthcheck: `pg_isready -U ctech -d ctech`

**redis** için:
- imaj `redis:7-alpine`
- `command`: kalıcılığı kapatın (`--save "" --appendonly no`)
- healthcheck: `redis-cli ping`

**api** için:
- `build.context: ./api`
- ortam değişkenleri: `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `REDIS_URL`
- port: `3000:3000`
- `depends_on`: postgres ve redis **healthy** olmadan başlamasın

**web** için:
- `build.context: ./web`
- ortam değişkeni: `API_UPSTREAM`
- port: `8080:8080`
- `depends_on`: api

Sonda `volumes:` bölümünde `pgdata` tanımlanmalı.

`DB_HOST` değerine dikkat: `localhost` değil, servis adı.

#### 2. Yığını ayağa kaldırın (5 dk)

```bash
docker compose config >/dev/null && echo "compose dosyasi gecerli"
docker compose up -d --build
docker compose ps
```

Gerçek çıktı (son satırlar):

```
 Container ctech-store-redis-1     Healthy
 Container ctech-store-postgres-1  Healthy
 Container ctech-store-api-1       Started
 Container ctech-store-web-1       Started
```

#### 3. Uygulamanın tam çalıştığını doğrulayın (5 dk)

```bash
curl -s localhost:3000/ready | python3 -m json.tool
```

Gerçek çıktı:

```json
{
    "status": "READY",
    "version": "2.0.0",
    "checks": {
        "warmup": {"status": "UP"},
        "database": {"status": "UP"},
        "cache": {"status": "UP"}
    }
}
```

Dün 503 dönen uç nokta bugün 200 dönüyor.

Veriyi görün ve cache'i kanıtlayın:

```bash
curl -s localhost:3000/api/products | grep -o '"source":"[a-z]*"'
curl -s localhost:3000/api/products | grep -o '"source":"[a-z]*"'
```

İlk istek `"source":"database"`, ikincisi `"source":"cache"` dönmeli.

Sipariş oluşturun:

```bash
curl -s -X POST localhost:3000/api/orders \
  -H 'Content-Type: application/json' \
  -d '{"customer":"Ayse Yilmaz","items":[{"productId":1,"quantity":2}]}' \
  | python3 -m json.tool | head -10
```

Tarayıcıda `http://localhost:8080` açın. Ürün listesi görünmeli.

#### 4. Compose'un sınırlarını ölçün (10 dk)

Bu adım Kubernetes'e neden geçtiğimizin cevabıdır.

**Self-healing yok:**

```bash
docker compose ps api
docker kill -s SIGKILL $(docker compose ps -q api)
sleep 5
docker compose ps api
curl -s -o /dev/null -w "api: HTTP %{http_code}\n" localhost:3000/health
```

`restart: unless-stopped` eklerseniz Docker yeniden başlatır, ama bu bir
**sağlık kontrolüne dayalı** iyileştirme değildir. Container ayakta ama
uygulama yanıt vermiyorsa Docker bunu bilmez.

```bash
docker compose up -d api
```

**Ölçekleme sınırlı:**

```bash
docker compose up -d --scale api=3
```

Ne oldu? Çalışma kâğıdına yazın.

İpucu: `ports: "3000:3000"` satırı host'ta tek bir portu bağlar.
Üç container aynı portu bağlayamaz.

`ports` satırını kaldırıp `web` üzerinden erişince ölçekleme çalışır ama
yük dağıtımını Docker'ın gömülü DNS'i round-robin ile yapar; sağlık
kontrolüne bakmaz.

```bash
docker compose up -d --scale api=1
```

**Tek düğüm:** Compose yalnızca çalıştığı makinededir. İkinci sunucuya
dağıtım yapamaz.

Üç eksiği çalışma kâğıdına yazın. Gün 7'de Kubernetes'in bunları nasıl
çözdüğünü göreceksiniz.

#### 5. Kalıcılığı doğrulayın ve commit edin (5 dk)

```bash
docker compose restart postgres
sleep 10
curl -s localhost:3000/api/orders/1 | python3 -m json.tool | head -5
```

Sipariş hâlâ orada.

```bash
git add docker-compose.yml
git commit -m "build: compose ile dort servis"
git push
```

Yığını **açık bırakın**; Lab 4'te lazım olacak.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-03/dogrula.sh 2
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `port is already allocated` | 3000 ya da 8080 başka container'da | `docker ps` ile bulun, `docker rm -f <ad>` |
| api "database DOWN" diyor | `DB_HOST` değeri `localhost` yazılmış | Servis adı olmalı: `postgres` |
| postgres sürekli yeniden başlıyor | Eski volume farklı şifreyle oluşmuş | `docker compose down -v` sonra `up` |
| Tablo yok, ürün listesi boş | Volume zaten doluydu, init çalışmadı | `docker compose down -v` yapın |
| web 502 dönüyor | api henüz hazır değil | 10 sn bekleyin; `docker compose logs api` |
| `depends_on ... condition` hatası | Eski compose sürümü | `docker compose version`; v2 gerekiyor |
| `--scale` sonrası hata | Port çakışması | Beklenen davranış; adım 4'ü okuyun |

### Bitirdiyseniz

- `docker compose down` ile `down -v` farkını deneyerek görün. Hangisi siparişi siler?
- `compose.override.yml` yazın: `LOG_LEVEL=debug` ve kaynak kodu bind mount.
  Geliştirme profilinde ne kazandırır?
- `profiles` kullanarak yalnızca `--profile test` verildiğinde çalışan bir
  servis ekleyin.
- `docker compose logs -f api` açıkken bir istek atın ve `correlation_id`
  alanını görün. Gün 10'da bu alanla kök neden bulacağız.
