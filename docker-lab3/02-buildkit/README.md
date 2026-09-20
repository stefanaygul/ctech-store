# BuildKit — Dört Yetenek

BuildKit, Docker'ın yeni build motoru ve **Docker 23+'ta varsayılan**.
Eski motordan farkı: build'i sıralı komut listesi değil, bir **DAG** olarak
çözer. Bundan da dört pratik yetenek doğuyor.

Kapalıysa açmak için: `export DOCKER_BUILDKIT=1`
Mount özellikleri için dosyanın başında `# syntax=docker/dockerfile:1.7` olmalı.

| # | Yetenek | Klasör | Tek cümlelik kazanç |
|---|---------|--------|----------------------|
| 1 | Cache mount    | [`01-cache-mount/`](01-cache-mount/)       | Bağımlılıklar katman invalidate olsa bile diskten gelir, ağdan inmez |
| 2 | Secret mount   | [`02-secret-mount/`](02-secret-mount/)     | Token build sırasında kullanılır, image'da iz bırakmaz |
| 3 | Paralel stage  | [`03-parallel-stages/`](03-parallel-stages/) | Bağımsız aşamalar aynı anda koşar (17.5sn → 7.2sn) |
| 4 | Multi-arch     | [`04-multi-arch/`](04-multi-arch/)         | Tek komut, tek tag, birden çok işlemci mimarisi |

---

## 1. Cache mount

**Problem.** `pip install` / `npm ci` / `apt-get install` indirdiği paketleri
katmanın içine yazar. `requirements.txt`'te tek karakter değişince katman
invalidate olur ve **her şey yeniden ağdan iner**.

**Çözüm.** Önbelleği katmanın dışında, BuildKit'in kalıcı cache'inde tut:

```dockerfile
RUN --mount=type=cache,id=pip,target=/root/.cache/pip,sharing=locked \
    pip install -r requirements.txt
```

Katman yeniden üretilse bile paketler diskten gelir. Cache image'a **girmez**,
yani boyutu da artırmaz.

> Dikkat: `--no-cache-dir` bayrağını kaldır. Cache'in dolmasını istiyoruz.

Paket yöneticisine göre hedef klasör, `sharing` modları → [`cache-targets.md`](01-cache-mount/cache-targets.md)

```bash
bash 01-cache-mount/demo.sh                         # ölçüldü: 18.6sn -> 12.3sn
docker buildx du                                    # cache ne kadar yer kaplıyor
docker builder prune --filter type=exec.cachemount  # temizle
```

> Kazanç ağ hızına ve bağımlılık boyutuna göre değişir. Bu üç paketlik demoda
> ~%35; gerçek projelerde (yüzlerce npm paketi, `mvn dependency:go-offline`)
> dakikalar mertebesine çıkar. CI runner'da etkisi en büyük olan yetenek budur.

## 2. Secret mount

**Problem.** Build sırasında private repo'dan bağımlılık çekmek için token
lazım. İlk akla gelen `--build-arg`. **Yapmayın:** ARG değeri image
geçmişinde kalır, image'ı çeken herkes okur.

```bash
docker history --no-trunc lab3:bad-arg | grep ghp_    # token orada
```

Katmanda dosya olarak bırakıp sonra `rm` etmek de işe yaramaz — katmanlar
immutable, dosya önceki katmanda durur (`docker save | tar -x | grep`).

**Çözüm.** Secret sadece o `RUN` süresince tmpfs olarak bağlanır:

```dockerfile
RUN --mount=type=secret,id=npm_token,required=true \
    TOKEN="$(cat /run/secrets/npm_token)" && npm ci --omit=dev
```

```bash
docker build --secret id=npm_token,src=token.txt .
NPM_TOKEN=ghp_xxx docker build --secret id=npm_token,env=NPM_TOKEN .
```

Katmana yazılmaz, `docker history`'de görünmez, build cache'e girmez.
Private git için kardeşi: `--mount=type=ssh` + `docker build --ssh default`.

```bash
bash 02-secret-mount/leak-test.sh   # üç yöntemi yan yana kanıtlar
```

> `docker save`'in OCI çıktısında katmanlar **gzip'li tar blob**'lar halinde
> durur; düz `grep -r` içlerini göremez (yanlış "temiz" sonucu verir).
> `leak-test.sh` her blob'u ayrıca açıp öyle arıyor.

Docker'ın kendi linter'ı da bu hatayı yakalıyor — CI'a koymaya değer:

```bash
docker build --check -f 02-secret-mount/Dockerfile.bad-arg .
# WARNING: SecretsUsedInArgOrEnv
```

## 3. Paralel stage

Birbirine bağımlı olmayan stage'ler aynı anda derlenir. `lint`, `test`, `build`
hepsi `base`'den türüyorsa üçü paralel koşar; toplam süre `max()` olur, `sum()`
değil. Çok modüllü projelerde kazanç belirgin.

BuildKit ayrıca **kullanılmayan dalları hiç çalıştırmaz** — `--target dev`
dediğinde prod stage'i build edilmez.

```bash
bash 03-parallel-stages/demo.sh                          # ölçüldü: 17.5sn vs 7.2sn
docker build --progress=plain -f 03-parallel-stages/Dockerfile.parallel .
```

## 4. Multi-arch

```bash
# docker driver tek mimari üretir; manifest list için container driver şart
docker buildx create --name lab3-builder --driver docker-container --use

docker buildx build --platform linux/amd64,linux/arm64 \
  -t <registry>/lab3:1.0.0 --push -f 04-multi-arch/Dockerfile.multiarch .

docker buildx imagetools inspect <registry>/lab3:1.0.0   # tek tag, iki mimari
```

İki yol var:

| | Naive (`Dockerfile.naive`) | Cross-compile (`Dockerfile.multiarch`) |
|---|---|---|
| Builder nerede koşar | hedef mimaride (QEMU emülasyon) | `--platform=$BUILDPLATFORM` → native |
| Hız | 3-10x yavaş | native hız |
| Gereksinim | `tonistiigi/binfmt --install all` | derleyicinin cross-compile desteği |

BuildKit'in hazır ARG'ları: `BUILDPLATFORM`, `TARGETPLATFORM`, `TARGETOS`,
`TARGETARCH`, `TARGETVARIANT`.

> Kurumda ARM (Graviton / Ampere) node varsa: aynı tag hem x86 hem ARM node'da
> çalışır, kubelet kendi mimarisine uyan manifest'i çeker. Ayrı tag ve ayrı
> pipeline gerekmez.

---

## Bonus — CI için cache export/import

Cache mount **lokal** diskte durur; CI runner her seferinde sıfırdan başlar.
Cache'i registry'ye taşı:

```bash
docker buildx build \
  --cache-to   type=registry,ref=<registry>/lab3:buildcache,mode=max \
  --cache-from type=registry,ref=<registry>/lab3:buildcache \
  -t <registry>/lab3:1.0.0 --push .

# GitHub Actions'ta:
  --cache-to type=gha,mode=max --cache-from type=gha
```

`mode=max` ara stage'lerin cache'ini de dışa aktarır (multi-stage'de şart).
