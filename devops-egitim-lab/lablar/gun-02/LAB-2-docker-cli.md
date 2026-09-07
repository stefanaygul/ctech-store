# Gün 2 · Modül 2 — Docker CLI ile çalışma
## Lab: Veritabanı container'ı, volume ile kalıcılık, ağ ve DNS

**Süre:** 40 dk · **Ön koşul:** Lab 1

### Modülden hatırlayın

- Container'ın yazılabilir katmanı container ile birlikte silinir.
  Kalıcılık isteniyorsa bu katmanın **dışına** yazmak gerekir.
- Üç depolama seçeneği: named volume (Docker yönetir), bind mount
  (siz seçersiniz), tmpfs (bellekte, uçucu).
- **Varsayılan `bridge` ağında container'lar birbirini isimle bulamaz.**
  Kendi oluşturduğunuz ağda bulur; Docker o ağlara bir DNS gömer.
- Container ayaktaysa `logs`, hiç başlamadıysa `inspect` okunur.

### Ne yapacaksınız

Müfredatın istediği üç şeyi yapacaksınız: veritabanı container'ını ayağa
kaldırmak, volume ile kalıcılığı test etmek, container silinip verinin
korunduğunu doğrulamak. Sonra iki container'ı birbiriyle konuşturacaksınız.

### Başlamadan önce

```bash
docker info --format 'Docker calisiyor: {{.ServerVersion}}'
docker ps -a --format '{{.Names}}' | head
```

Kalan demo container'ı varsa temizleyin.

### Adımlar

#### 1. Volume'suz veritabanı ve veri kaybı (10 dk)

Komutu **kendiniz kurun**. Gereken parçalar: `docker run -d`, `--name demo-db`,
üç ortam değişkeni (`POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`),
imaj `postgres:16-alpine`.

Hazır olmasını bekleyin:

```bash
until docker exec demo-db pg_isready -U ctech -d ctech; do sleep 2; done
```

Beklenen çıktı:

```
/var/run/postgresql:5432 - accepting connections
```

Veri yazın:

```bash
docker exec demo-db psql -U ctech -d ctech \
  -c "CREATE TABLE notlar (id serial primary key, metin text);"
docker exec demo-db psql -U ctech -d ctech \
  -c "INSERT INTO notlar (metin) VALUES ('volume yokken yazildi');"
docker exec demo-db psql -U ctech -d ctech -c "SELECT * FROM notlar;"
```

Gerçek çıktı:

```
CREATE TABLE
INSERT 0 1
 id |         metin
----+-----------------------
  1 | volume yokken yazildi
(1 row)
```

Şimdi silin ve aynı komutla yeniden oluşturun:

```bash
docker rm -f demo-db
# aynı docker run komutunu tekrar çalıştırın
until docker exec demo-db pg_isready -U ctech -d ctech; do sleep 2; done
docker exec demo-db psql -U ctech -d ctech -c "SELECT * FROM notlar;"
```

Gerçek çıktı:

```
ERROR:  relation "notlar" does not exist
LINE 1: SELECT * FROM notlar;
                      ^
```

Tablo bile yok. Aldığınız hatayı çalışma kâğıdına **birebir** yazın.

#### 2. Named volume ile aynı test (10 dk)

```bash
docker rm -f demo-db
docker volume create demo-veri
```

Aynı `docker run` komutuna tek parametre ekleyin:
`-v demo-veri:/var/lib/postgresql/data`

Tabloyu ve satırı tekrar oluşturun, sonra container'ı silip yeniden kurun ve
sorgulayın.

Gerçek çıktı:

```
 id |          metin
----+--------------------------
  1 | named volume ile yazildi
(1 row)
```

Volume'un host'ta nerede durduğunu bulun:

```bash
docker volume inspect demo-veri --format 'mountpoint: {{.Mountpoint}}'
```

Gerçek çıktı:

```
mountpoint: /var/lib/docker/volumes/demo-veri/_data
```

Çalışma kâğıdına yazın.

#### 3. Teşhis komutlarını kullanın (8 dk)

Bilerek bozuk bir container çalıştırın:

```bash
docker run -d --name bozuk postgres:16-alpine
```

`POSTGRES_PASSWORD` verilmedi. Üç komutu sırayla çalıştırın ve her birinin
**ne söylediğini** çalışma kâğıdına yazın:

```bash
docker ps -a --filter name=bozuk
docker logs bozuk | tail -20
docker inspect -f '{{.State.ExitCode}} {{.State.Error}}' bozuk
```

Sonra karar verin: hangi komut size cevabı verdi? Diğer ikisi ne işe yaradı?

Bu ayrımı Gün 7'de Kubernetes'te tekrar kullanacaksınız: pod `Running`
değilse `kubectl logs` değil `kubectl describe` okunur.

#### 4. İki container'ı konuşturun (12 dk)

Önce varsayılan ağda deneyin:

```bash
docker rm -f n1 n2 2>/dev/null
docker run -d --name n1 alpine:3.20 sleep 300
docker run -d --name n2 alpine:3.20 sleep 300
docker exec n2 ping -c1 -W2 n1
docker exec n2 ping -c1 -W2 $(docker inspect -f '{{.NetworkSettings.IPAddress}}' n1)
```

Gerçek sonuç:

```
n2 -> n1 (isimle) : BASARISIZ (isim cozulemedi)
n2 -> n1 (IP ile) : BASARILI
```

Şimdi kendi ağınızda:

```bash
docker rm -f n1 n2
docker network create ctech-deneme
docker run -d --name n1 --network ctech-deneme alpine:3.20 sleep 300
docker run -d --name n2 --network ctech-deneme alpine:3.20 sleep 300
docker exec n2 ping -c1 -W2 n1
docker exec n2 nslookup n1
```

Gerçek sonuç:

```
n2 -> n1 (isimle) : BASARILI
nslookup n1       : Address: 172.21.0.2
```

Farkın sebebini çalışma kâğıdına yazın.

Bu, Gün 3'te Compose yazarken `DB_HOST: postgres` yazabilmenizin sebebidir:
Compose her projeye kendi ağını kurar.

Ağ modlarını karşılaştırın:

```bash
docker run --rm --network none alpine:3.20 ip -o addr show | wc -l
docker run --rm                alpine:3.20 ip -o addr show | wc -l
```

Beklenen: `none` ile 2 (yalnız lo), varsayılan ile 3 (lo + eth0).

#### 5. Temizleyin

```bash
docker rm -f demo-db bozuk n1 n2 2>/dev/null
docker volume rm demo-veri 2>/dev/null
docker network rm ctech-deneme 2>/dev/null
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-02/dogrula.sh 2
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `pg_isready` uzun süre yanıt vermiyor | İlk açılışta şema kuruluyor | 20 sn bekleyin, sonra `docker logs demo-db` |
| `password authentication failed` | Eski volume farklı şifreyle oluşmuş | `docker volume rm demo-veri` yapıp baştan |
| `docker run` "name already in use" | Önceki container silinmedi | `docker rm -f <ad>` |
| İsimle ping çalışmıyor | Varsayılan bridge ağındasınız | Kendi ağınızı oluşturun |
| `docker network rm` "has active endpoints" | Ağa bağlı container var | Önce container'ları silin |
| `nslookup` komutu yok | Alpine'da `bind-tools` gerekebilir | `ping` ile test edin, yeterlidir |

### Bitirdiyseniz

- `docker diff <container>` çalıştırın. `A`, `C`, `D` harfleri ne anlama geliyor?
  Lab 1'deki katman demosuyla ilişkisini kurun.
- Aynı container'ı iki ağa birden bağlayın (`docker network connect`).
  İçeride `ip addr` kaç arayüz gösteriyor?
- `docker run --rm --network container:<ad> alpine ip addr` deneyin.
  Bu mod ne işe yarar? Kubernetes'te pod içindeki container'lar bunu kullanır.
- `docker stats --no-stream` çıktısındaki `MEM USAGE / LIMIT` sütununa bakın.
  Limit nereden geliyor? Lab 1'deki cgroup demosuyla bağlantısı ne?
