# Lab 4 — Compose: Healthcheck, Profiles, Override

> İleri Docker, Compose ve Image Yönetimi — Gün 4
> Üç konu, her biri ~2 dakikalık canlı demo.

```
docker-lab4/
├── app/ + Dockerfile              # acilista DB'ye baglanan, baglanamazsa OLEN kucuk servis
├── docker-compose.broken.yml      # 1) healthcheck YOK  -> api cokuyor
├── docker-compose.fixed.yml       # 1) healthcheck VAR  -> api ayakta
├── demo-healthcheck.sh
├── docker-compose.yml             # 2-3) TEMEL tanim + profiles
├── docker-compose.override.yml    # 3) dev farklari (OTOMATIK yuklenir)
├── docker-compose.prod.yml        # 3) prod farklari (acikca -f ile)
└── demo-profiles-override.sh
```

---

## 1. Healthcheck — "başladı" ≠ "hazır"

```bash
bash demo-healthcheck.sh
```

`api` gerçek uygulamalar gibi davranıyor: açılışta DB'ye bağlanır,
bağlanamazsa **retry yapmadan ölür**. Fail-fast doğru bir tercih — ama o
zaman sıralamayı orkestratörün garanti etmesi gerekir.

**Önce (`docker-compose.broken.yml`):**

```yaml
depends_on:
  - db        # SADECE "container basladi" demek
```

Postgres container'ı anında başlar, ama `initdb` bitene kadar TCP 5432'yi
dinlemez. `api` o aralıkta bağlanır → `connection refused` → `exit 1`.

**Sonra (`docker-compose.fixed.yml`):**

```yaml
db:
  healthcheck:
    test: ["CMD-SHELL", "pg_isready -U app -d appdb -h 127.0.0.1"]
    interval: 2s
    retries: 15
    start_period: 5s
api:
  depends_on:
    db:
      condition: service_healthy    # <-- tek fark
```

Tek satırlık fark, `api` artık db sağlıklı olana kadar hiç başlatılmıyor.

### Sınıfta vurgulanacak üç ayrıntı

**`-h 127.0.0.1` neden şart?** `initdb` sırasında Postgres geçici bir sunucu
açar ama sadece unix socket'i dinler. Düz `pg_isready` o anda "hazır" der →
**yanlış pozitif**, yarış geri gelir. TCP'yi zorlayınca gerçeği ölçersin.
Healthcheck, servisin gerçekten kullanılan yolunu test etmelidir.

**`start_period` bir grace period'dur**, gecikme değil. Bu süre içindeki
başarısız denemeler `retries` sayacını harcamaz.

**`restart: on-failure` bunu çözmez.** Container ölür, yeniden başlar,
tekrar ölür. Sonunda ayağa kalkar ama loglar gürültüyle dolar, açılış
yavaşlar ve K8s'te bunun adı `CrashLoopBackOff`'tur. Sıralamayı düzelt,
semptomu değil.

**`condition` seçenekleri:** `service_started` (varsayılan, kısa yazım),
`service_healthy` (healthcheck geçti), `service_completed_successfully`
(migration/seed job'ları için).

---

## 2. Profiles — aynı dosyada, ama her zaman çalışmayan servisler

```bash
docker compose up -d --wait                  # sadece db + api
docker compose --profile test run --rm seed  # test veri ureteci
docker compose --profile tools up -d adminer # DB arayuzu
```

`profiles` alanı tanımlı bir servis, o profil **adıyla istenmedikçe hiç
başlamaz** — `docker compose up` onu görmezden gelir:

```yaml
seed:
  image: postgres:16-alpine
  profiles: ["test"]        # <-- normal 'up' bunu atlar
```

Kazanç: test veri üreteci, admin arayüzü, load generator gibi yardımcı
servisler **aynı dosyada** durur ama normal kullanımda ayağa kalkmaz.
Ayrı bir `docker-compose.test.yml` kopyasına gerek kalmaz.

Profilli servisler `docker compose config --services` çıktısında bile
görünmez; hepsini görmek için:

```bash
docker compose config --profiles              # tanimli profil adlari
docker compose --profile "*" config --services # tum servisler
```

---

## 3. Override dosyaları — beş kopya problemi

**Yapmazsanız ne olur:** Compose dosyanızın beş kopyası olur — biri dev,
biri test, biri demo için. İkisi güncellenir, üçü unutulur. Sonra "bende
çalışıyordu" başlar.

**Desen:** Ortak tanım `docker-compose.yml`'de, ortama özgü **fark** ayrı
dosyada.

| Dosya | Ne var | Nasıl yüklenir |
|-------|--------|----------------|
| `docker-compose.yml` | image, depends_on, healthcheck, volume | her zaman |
| `docker-compose.override.yml` | dev: port yayını, `LOG_LEVEL=debug` | **otomatik** |
| `docker-compose.prod.yml` | prod: secret, 3 replica, cpu/mem limit | `-f` ile açıkça |

```bash
docker compose up -d --wait                                        # dev
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d  # prod
docker compose config                                              # birlesmis sonuc
```

`-f` verdiğin anda `override.yml` **devre dışı kalır**. Bu bir kaza değil,
özellik: dev ayarlarının yanlışlıkla prod'a sızmasını engeller.

`POSTGRES_PASSWORD` base'de bilerek **yok** — dev'de düz metin, prod'da
secret dosyası. Ortama özgü olan base'e girmez.

> Birleştirme kuralı: skaler değerler (string, sayı) **ezilir**; listeler
> (`ports`, `volumes`) **eklenir**. Bir listeyi override ile silemezsin —
> bu yüzden base'e ortama özgü liste koymamak gerekir.

```bash
bash demo-profiles-override.sh
```

**Gün 8 bağlantısı:** Helm values'ta aynı fikrin daha gelişmişini göreceğiz —
`values.yaml` + `values-prod.yaml`. Aynı problem, aynı çözüm, farklı katman.

---

## Tartışma soruları

1. `healthcheck` `curl localhost:8080/healthz` diyor. Uygulama DB'ye erişemezken bu healthcheck ne döner? Doğru davranış hangisi?
2. `depends_on: condition: service_healthy` K8s'te karşılığı ne? (İpucu: initContainer / readinessProbe)
3. `docker compose config` çıktısını CI'da diff'lemek neden işe yarar?
4. Base dosyaya `ports` koysaydık prod'da onu nasıl kaldırırdık?
