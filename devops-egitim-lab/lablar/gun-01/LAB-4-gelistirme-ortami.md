# Gün 1 · Modül 4 — Geliştirme ortamının hazırlanması
## Lab: Ortamın uçtan uca doğrulanması

**Süre:** 30 dk · **Ön koşul:** Lab 2

### Modülden hatırlayın

- Docker daemon'ın yapılandırması `/etc/docker/daemon.json` içindedir.
- Kurumsal registry çoğu zaman TLS'sizdir ya da özel sertifika kullanır;
  daemon buna göre ayarlanmalıdır.
- Bu eğitimde registry TLS'siz çalışır ve `insecure-registries` listesindedir.
  Bu yalnızca izole eğitim ağı için kabul edilebilir bir tercihtir.

### Ne yapacaksınız

Eğitimin kalan dokuz gününde kullanacağınız her bileşeni tek tek çalıştırıp
**kanıt** toplayacaksınız. Amaç "kurulu mu" değil, "gerçekten çalışıyor mu".

Bugün bulunmayan bir eksik, Gün 4'te pipeline hatası olarak karşınıza çıkar.

### Başlamadan önce

```bash
cd ~/ctech-store
git status --short
```

Çıktı boş olmalı.

### Adımlar

#### 1. Otomatik doğrulamayı çalıştırın (5 dk)

```bash
~/lab/ortam/dogrula-ortam.sh --rol katilimci --egitmen-ip <EGITMEN_IP>
```

Örnek çıktı:

```
[PASS] Docker daemon calisiyor
[PASS] docker compose eklentisi var
[PASS] Docker imaj calistirabiliyor
[PASS] gitlab.egitim.local cozumleniyor
[PASS] GitLab web arayuzu erisilebilir
[PASS] Container Registry erisilebilir
[PASS] SonarQube erisilebilir ve UP
...
19/19 kontrol gecti
```

`FAIL` satırlarını not edin. Sonraki adımlar bu satırların ne anlama geldiğini gösterir.

#### 2. Docker daemon yapılandırmasını okuyun (3 dk)

```bash
docker info --format 'Surum: {{.ServerVersion}}  Depolama: {{.Driver}}'
docker info | grep -A3 'Insecure Registries'
cat /etc/docker/daemon.json
```

`registry.egitim.local:5050` listede olmalı. Yoksa registry'ye push edemezsiniz.

#### 3. Registry'ye kimlik doğrulayın (3 dk)

```bash
docker login registry.egitim.local:5050 -u <KATILIMCI>
```

Şifre olarak GitLab şifrenizi girin. Beklenen çıktı:

```
Login Succeeded
```

Kimlik bilgisinin nereye yazıldığını görün:

```bash
python3 -m json.tool ~/.docker/config.json
```

Bu dosya düz metin base64 içerir; şifrelenmez. Kurumsal ortamda
credential helper kullanılır.

#### 4. Push ve pull yapabildiğinizi kanıtlayın (7 dk)

Gün 3'te lazım olacak yetkinin bugünden çalıştığını gösterin.

```bash
docker pull alpine:3.20
docker tag alpine:3.20 registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/deneme:ilk
docker push registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/deneme:ilk
```

Beklenen çıktı (son satır):

```
ilk: digest: sha256:... size: 528
```

Geri çekebildiğinizi de doğrulayın:

```bash
docker rmi registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/deneme:ilk
docker pull registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/deneme:ilk
```

Tarayıcıda **Deploy > Container Registry** bölümünden `deneme` deposunu silin.
Registry'yi baştan temiz bırakın.

#### 5. İlk container'ı çalıştırın (5 dk)

```bash
docker run --rm alpine:3.20 sh -c 'echo "container calisti"; cat /etc/alpine-release'
```

Beklenen çıktı:

```
container calisti
3.20.6
```

Şimdi uygulamayı container'sız çalıştırıp uç noktaları görün:

```bash
cd ~/ctech-store/api
npm ci
npm start
```

Başka bir terminalde:

```bash
curl -s localhost:3000/health; echo
curl -s -o /dev/null -w "ready: HTTP %{http_code}\n" localhost:3000/ready
curl -s localhost:3000/api/version; echo
```

Gerçek çıktı:

```
{"status":"UP","version":"2.0.0","instance":"local","uptime_seconds":12}
ready: HTTP 503
{"name":"Ctech Store","version":"2.0.0","theme":"mavi","instance":"local","node":"v20.20.2"}
```

`/ready` neden 503? Postgres ve Redis henüz yok. `/health` sürecin ayakta
olduğunu, `/ready` bağımlılıkların hazır olduğunu söyler. Bu ayrımı Gün 8'de
Kubernetes probe'larıyla tekrar kullanacağız.

`Ctrl-C` ile durdurun.

#### 6. SSH ve Ansible hedeflerini kontrol edin (4 dk)

Gün 6'da kullanacağınız iki sunucu simülasyonu bugünden ayakta olmalı.

```bash
docker ps --filter name=ctech-app --format '{{.Names}}\t{{.Status}}'
ssh -i ~/.ssh/ctech_lab -p 2201 deploy@localhost 'hostname; node --version'
```

Beklenen çıktı:

```
ctech-app1	Up 2 hours
ctech-app2	Up 2 hours
app1
v20.20.2
```

#### 7. GitLab ve SonarQube arayüzlerine girin (3 dk)

Tarayıcıda açın ve giriş yapın:

- `http://gitlab.egitim.local` — kendi kullanıcınız
- `http://sonar.egitim.local:9000` — eğitmenin verdiği hesap

İkisinde de giriş yapabildiğinizi teyit edin. Gün 5'te lazım olacak.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-01/dogrula.sh
```

Tüm kontroller geçmeden günü kapatmayın.

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `docker login` "http: server gave HTTP response to HTTPS client" | `insecure-registries` tanımlı değil | `docker info \| grep -A2 Insecure`; yoksa eğitmene söyleyin |
| `docker push` "denied: access forbidden" | Yanlış proje yolu | Yol `egitim/<KATILIMCI>-ctech-store/...` olmalı |
| `npm ci` EBADENGINE | Node sürümü 20'nin altında | `node --version`; makine hazırlığı eksik |
| `curl localhost:3000` "connection refused" | Uygulama başlamadı | `npm start` çalıştıran terminale bakın |
| `ssh` "Permission denied" | Anahtar izinleri geniş | `chmod 600 ~/.ssh/ctech_lab` |
| `ssh` "Connection refused" | Hedef container kapalı | `docker start ctech-app1 ctech-app2` |
| SonarQube açılmıyor | Servis ayakta değil | Eğitmene haber verin |

### Bitirdiyseniz

- `/metrics` uç noktasını açıp Prometheus formatını inceleyin:
  ```bash
  curl -s localhost:3000/metrics | grep ctech_http_requests_total
  ```
- Uygulamayı `LOG_LEVEL=debug npm start` ile çalıştırıp loglardaki
  `correlation_id` alanını inceleyin. Aynı isteğin birden fazla log satırında
  aynı kimliği taşıdığını görün. Gün 10'da bu alan üzerinden kök neden bulacağız.
- Dışarıdan gelen kimliğin korunduğunu doğrulayın:
  ```bash
  curl -i -H "X-Correlation-Id: benim-kimligim" localhost:3000/api/version | grep -i correlation
  ```
- `docker system df` çalıştırın. Bugün ne kadar yer kullanıyorsunuz?
  Gün 10'da bu sayıyı tekrar bakacağız.
