# Gün 2 · Modül 3 — Dockerfile yazımı
## Lab: Örnek uygulama için çalışan bir Dockerfile

**Süre:** 40 dk · **Ön koşul:** Lab 2

### Modülden hatırlayın

- `ENTRYPOINT` ne çalıştığını, `CMD` varsayılan argümanları söyler.
  `docker run imaj ekstra` yazıldığında `CMD` ezilir, `ENTRYPOINT` ezilmez.
- **Exec form** (`CMD ["a","b"]`) komutu doğrudan çalıştırır.
  **Shell form** (`CMD a b`) araya `/bin/sh -c` koyar.
- Shell formda kabuk PID 1 olur. `docker stop` SIGTERM'i PID 1'e gönderir;
  kabuk iletmezse uygulamanız haberdar olmaz ve 10 saniye sonra SIGKILL yer.
- Build bağlamı, `docker build` komutunun son argümanıdır ve tamamı daemon'a
  gönderilir. `.dockerignore` bunu ve imaja giren dosyaları sınırlar.
- Katman önbelleği: bir katman değişirse ondan sonraki tüm katmanlar yeniden çalışır.
  Az değişenden çok değişene doğru sıralayın.

Demo 04'te ölçülen fark:

| Yazım | `docker stop` | Çıkış kodu | Temiz kapandı mı |
|---|---|---|---|
| `CMD /uygulama.sh && echo bitti` | 10 sn | 137 | Hayır |
| `CMD ["/uygulama.sh"]` | 1 sn | 0 | Evet |
| `CMD ["npm", "start"]` | 10 sn | 137 | Hayır |
| `CMD ["node", "src/index.js"]` | 0,1 sn | 0 | Evet |

### Ne yapacaksınız

Örnek uygulama için **kendi Dockerfile'ınızı yazacaksınız**. Hazır bir dosya
kopyalamayacaksınız. Sonra yazdığınızı sinyal testinden ve önbellek testinden
geçireceksiniz.

### Başlamadan önce

```bash
cd ~/ctech-store
cat api/Dockerfile.iskelet
node -p "require('./api/package.json').engines.node"
node -p "require('./api/package.json').scripts.start"
```

Son iki komut size temel imaj sürümünü ve başlatma komutunu söyler.

### Adımlar

#### 1. İskeleti doldurun (20 dk)

```bash
cp api/Dockerfile.iskelet api/Dockerfile
```

Yedi TODO var. Her biri için vereceğiniz karar:

| TODO | Karar |
|---|---|
| 1 | Temel imaj hangisi ve neden |
| 2 | Çalışma dizini |
| 3 | Önce hangi dosyalar kopyalanmalı |
| 4 | `npm ci` mi `npm install` mi, hangi bayrakla |
| 5 | Kaynak kod nereye |
| 6 | Hangi port belgelenecek |
| 7 | `CMD` hangi biçimde |

Bilgi kaynakları:
- `api/package.json` → `engines.node`, `scripts.start`
- `api/src/config.js` → varsayılan port
- Modülün anlatımı ve yukarıdaki hatırlatma

Takılırsanız `~/lab/lablar/gun-02/ipuclari.md` dosyasını **sırayla** okuyun.
Hepsini birden okumayın; her ipucu bir sonrakini gereksiz kılabilir.

Build edin ve çalıştırın:

```bash
docker build -t ctech-api:v1 api
docker run -d --name ctech-api -p 3000:3000 ctech-api:v1
sleep 3
curl -s localhost:3000/health; echo
curl -s -o /dev/null -w "ready: HTTP %{http_code}\n" localhost:3000/ready
```

Gerçek çıktı:

```
{"status":"UP","version":"2.0.0","instance":"a1b112b303d6","uptime_seconds":3}
ready: HTTP 503
```

`instance` alanı container kimliğidir. Gün 9'da rolling update sırasında
hangi pod'un yanıt verdiğini bu alandan izleyeceğiz.

#### 2. Sinyal testinden geçirin (10 dk)

Demoda gördüğünüz testi kendi imajınıza uygulayın:

```bash
docker rm -f ctech-api 2>/dev/null
docker run -d --name ctech-api ctech-api:v1
sleep 3
docker exec ctech-api ps -o pid,args | head -3
time docker stop ctech-api
docker inspect -f '{{.State.ExitCode}}' ctech-api
docker logs ctech-api | tail -2
docker rm -f ctech-api
```

Çalışma kâğıdına yazın:

| Ölçüm | Sizin değeriniz |
|---|---|
| PID 1 hangi süreç | |
| `docker stop` süresi | |
| Çıkış kodu | |
| Log'da "closed cleanly" var mı | |

**Çıkış kodunuz 0 değilse `CMD` satırınızı gözden geçirin.** PID 1
uygulamanın kendisi olmalı.

#### 3. Önbellek davranışını ölçün (10 dk)

```bash
# Kaynak kodda değişiklik
touch api/src/index.js
docker build -t ctech-api:v1 api 2>&1 | grep -E 'CACHED|npm ci'
```

```bash
# Bağımlılık tanımında değişiklik
npm --prefix api pkg set scripts.deneme="echo x"
docker build -t ctech-api:v1 api 2>&1 | grep -E 'CACHED|npm ci'
npm --prefix api pkg delete scripts.deneme
```

Çalışma kâğıdına yazın:

| Değişiklik | `npm ci` katmanı |
|---|---|
| Kaynak kodda | CACHED / yeniden çalıştı |
| package.json'da | CACHED / yeniden çalıştı |

Dockerfile'ınızdaki satır sırası bunu nasıl etkiliyor?

#### 4. Commit edin

```bash
git add api/Dockerfile
git commit -m "build: api icin Dockerfile eklendi"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-02/dogrula.sh 3
```

Betik imajı build eder, container'ı çalıştırır, `/health` sorgular ve
**sinyal testini gerçekten yapar**.

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `COPY failed: file not found` | Build bağlamı yanlış dizin | Komut `docker build ... api`; yollar `api/` içine göre |
| `npm ci` "can only install with an existing package-lock.json" | Lock dosyası kopyalanmadı | İki dosyayı da kopyalayın |
| Container açılıp hemen kapanıyor | `CMD` yanlış dosya gösteriyor | `docker logs`; doğru yol `src/index.js` |
| `docker stop` 10 saniye sürüyor | PID 1 uygulamanız değil | `docker exec ... ps -o pid,args` |
| Çıkış kodu 137 | SIGKILL ile öldürüldü | Aynı sebep; `CMD` biçimini düzeltin |
| Build çok yavaş | `.dockerignore` yok | Lab 4'te çözeceğiz |
| `curl localhost:3000` bağlanamıyor | `-p 3000:3000` unutuldu | `EXPOSE` port açmaz, `-p` açar |

### Bitirdiyseniz

- `docker history ctech-api:v1` çıktısına bakın. Kaç katman var, en büyüğü hangisi?
- `ENTRYPOINT ["node"]` ekleyip `CMD ["src/index.js"]` yapın.
  `docker run ctech-api:v1 --version` ne oldu?
  `docker run --entrypoint sh -it ctech-api:v1` çalışıyor mu?
- Aynı Dockerfile'ı `node:20-slim` ile build edip boyutu karşılaştırın.
- `ARG NODE_SURUM` ekleyip `--build-arg` ile dışarıdan verin.
  `docker history` çıktısında bu değer görünüyor mu? Sır geçirmek için neden uygun değil?
