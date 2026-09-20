# uygulama (siparis-servisi, K8s surumu)

Gun 7-8 demolarinda cluster'a koyacagimiz uygulama. Bagimlilik yok, tek dosya.
Job/CronJob icin `migrate.sh` ve `temizle.sh` image icinde.

Build (iki surum, ayni kod; sadece SURUM etiketi farkli):

    docker build -t uygulama:1.4.0 --build-arg SURUM=1.4.0 .
    docker build -t uygulama:1.5.0 --build-arg SURUM=1.5.0 .

Cluster'a yukleme (registry yok, dogrudan node'lara kopyalanir):

    kind load docker-image uygulama:1.4.0 uygulama:1.5.0 --name egitim

Uc noktalar:

| Yol        | Ne yapar                                                  |
|------------|-----------------------------------------------------------|
| /          | surum, pod adi, log seviyesi                              |
| /health    | liveness icin: her zaman 200                              |
| /ready     | readiness icin: bakim modunda 503                         |
| /bakim?ac=1| bakim modunu acar (/ready 503 doner), ac=0 kapatir        |
| /ayar      | ortam degiskenleri + /etc/uygulama altindaki dosyalar     |
| /hesapla   | ~100 ms CPU yakar (HPA yuk demosu)                        |

Davranislar (ortam degiskeniyle):

- ACILIS_SURESI=10  -> port 10 saniye sonra acilir (probe demolari)
- DB_HOST var, DB_PASSWORD yok -> hata basip cikar (CrashLoopBackOff vakasi)
- BELLEK_TUKET_MB=200 -> acilista 200 MB ayirir (OOMKilled demosu)
- LOG_LEVEL=debug -> her istek loglanir

Betikler:

- `./migrate.sh` — Job demosu; `FAIL=1` ile bilincli basarisizlik
- `./temizle.sh --older-than=30d` — CronJob demosu
