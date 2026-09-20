# Lab 5 — Sürüm Bilgisini Image'a Taşımak: Etiketleme Disiplini

> İleri Docker, Compose ve Image Yönetimi — Gün 5
> Üç kural, üç demo. Her demo ~2 dakika.

```
docker-lab5/
├── app/ + Dockerfile          # /version endpoint'i: kendi surumunu soyleyen servis
├── build.sh                   # DOGRU desen: surum + commit + OCI label
├── demo-1-latest-yalan.sh     # 1) latest kullanmayin
├── demo-2-degismez-etiket.sh  # 2) etiket bir kez yazilir  (lokal registry ile)
├── demo-3-promotion.sh        # 3) ortam adi etiketi olmaz
└── cleanup.sh
```

Ön koşul: Docker 23+. Demo 2 lokal bir `registry:2` container'ı ayağa kaldırır (port 5555).

---

## Kural 1 — `latest` kullanmayın

```bash
bash demo-1-latest-yalan.sh
```

`latest` bir kimlik değil, bir **işaret**. Hareketli bir etiket: aynı isim dün
başka bir image'ı gösteriyordu, bugün başkasını gösteriyor.

Demo tam olarak bunu yapıyor — aynı `lab5-demo:latest` etiketiyle iki farklı kod
build ediliyor:

```
latest -> sha256:f8d4726afb761cec185     # dun
latest -> sha256:69f381a1467713c3682     # bugun
Image ayni mi? -> HAYIR
```

Pratik sonucu şu: üretimde bir sorun çıktı, "hangi kod çalışıyor" diye sordunuz.
Cevap `latest`. Bu hiçbir şey söylemiyor. Hangi commit'ten üretildi, ne zaman
build edildi, içinde hangi düzeltme var — bilmiyorsunuz. Dünkü image de silinmiş
değil, ama artık **adsız** (`<none>:<none>`); geri dönmek için elinizde sadece
hiçbir yere yazmadığınız bir ID var.

**Doğru desen: sürüm numarası ve commit kimliğini birlikte kullanın.**

```bash
bash build.sh                 # VERSION=2.3.0 bash build.sh
```

```
acme/order-service:2.3.0-9f3c1ab77e40   <- DEGISMEZ kimlik, deploy bunu kullanir
acme/order-service:2.3.0                <- okunabilir takma ad, release'te bir kez
acme/order-service:2.3                  <- minor stream, patch'lerde bilerek kayar
```

Etikete baktığınızda hem hangi sürüm olduğunu hem hangi commit'ten geldiğini
görüyorsunuz. Aynı bilgi üç yerde birden duruyor:

| Nerede | Nasıl okunur |
|--------|--------------|
| Etikette | `2.3.0-9f3c1ab77e40` |
| Image label'ında (OCI) | `docker inspect -f '{{.Config.Labels}}'` |
| Binary'nin içinde (ldflags) | `curl localhost:8080/version` |

Etiket kaybolabilir, label ve binary kaybolmaz. Üçünü birden koymak, çalışan bir
container'dan geriye doğru commit'e ulaşmayı garanti eder.

---

## Kural 2 — Etiket bir kez yazıldıktan sonra değiştirilmez

```bash
bash demo-2-degismez-etiket.sh
```

Buna **değişmez etiket (immutable tag)** deniyor ve registry seviyesinde
kilitlenebiliyor.

Demo gerçek bir olay senaryosunu canlandırıyor:

```
1 Ocak   v2.3.0 release edildi        -> digest sha256:2f08477c...
15 Ocak  birisi hotfix yapip AYNI etiketle push etti -> digest sha256:f98c57cc...
20 Ocak  uretimde sorun, "v2.3.0'a donelim"
         etiketle cektik   -> feature=hotfix-typo   commit=bbbb222
         Bekledigimiz      -> feature=baseline      commit=aaaa111
```

Dönmek istediğiniz yere dönemiyorsunuz, **çünkü orası artık orası değil.**

Kaçış kapısı digest ile pinlemek:

```bash
docker pull order-service@sha256:2f08477c...   # bu her zaman ayni image
```

Ama çözüm herkesin digest ezberlemesi değil. Çözüm üç katmanlı:

1. **Etikete zaten commit sha'sı yazın** — `2.3.0-9f3c1ab77e40` doğal olarak tekrar üretilemez.
2. **Registry'de tag immutability açın** — ECR "Tag immutability", GHCR immutable versions, Harbor "Tag Immutability Rules", Artifactory retention. Aynı etiketle ikinci push registry tarafından reddedilir.
3. **Deploy manifest'inde digest'i de taşıyın** — K8s: `image: acme/order-service:2.3.0-9f3c1ab77e40@sha256:...`

> Not: `docker pull` varsayılan olarak etiketi çözer, digest'i değil. Yani "ben
> aynı etiketi pull ediyorum, aynı şeyi alıyorum" varsayımı yanlıştır.

---

## Kural 3 — Ortam adı etiketi olmaz

```bash
bash demo-3-promotion.sh
```

`myapp:prod` diye bir şey yazmayın. Çünkü aynı image ortamlar arasında
**ilerlemeli**, yeniden etiketlenmemeli — daha doğrusu yeniden **build
edilmemeli**.

Demo, `:prod` etiketini yeniden build ederek üretiyor:

```
staging'de test edilen: 3eef4d3aa04c8c648d5
prod'a giden:           932d7b959d701bc8ba6
Ayni mi? -> HAYIR   <-- test ettiginiz sey uretime gitmedi
```

Kaynak kod aynı, commit aynı, `--build-arg`'lar aynı. Yine de farklı bir image
çıktı: base image güncellenmiş olabilir, timestamp değişti, bir bağımlılık
yeniden çözüldü. Build **tekrarlanabilir değildir**; bu yüzden "aynı kodu
tekrar build ederim" bir garanti değil.

Doğru olan promotion: build bir kez yapılır, sonra sadece işaret eklenir.

```
acme/order-service:2.3.0-9f3c1ab77e40  a331ae2de6db
acme/order-service:staging-current     a331ae2de6db
acme/order-service:prod-current        a331ae2de6db     <- ucu de AYNI artifact
```

Test ettiğiniz image ile üretime çıkan image **aynı** olmalı. Ortam bilgisi
image'ın içinde değil, deploy config'inde durur (Helm values, kustomize overlay,
env var). Beşinci günün ikinci yarısında buna **build promotion** adıyla
döneceğiz.

---

## Özet — üç kural

| # | Kural | Yanlış | Doğru |
|---|-------|--------|-------|
| 1 | Etiket kimlik olmalı | `myapp:latest` | `myapp:2.3.0-9f3c1ab77e40` |
| 2 | Etiket değişmez | aynı tag'e ikinci push | registry tag immutability + sha'lı tag |
| 3 | Ortam adı etiketi olmaz | `myapp:prod` (yeniden build) | tek artifact + promotion |

CI'da tek satırlık kontrol:

```bash
[[ "$TAG" == *"latest"* || "$TAG" == *"prod"* ]] && { echo "yasak etiket: $TAG"; exit 1; }
```

Temizlik:

```bash
bash cleanup.sh
```
