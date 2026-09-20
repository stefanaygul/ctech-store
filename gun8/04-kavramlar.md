# Gun 8 - kavramlar, kisa kisa

## ConfigMap / Secret

Konfig image'dan ayrilir. CM: duz ayar. Secret: hassas; base64 kodlama
sifreleme degil. `stringData` yazimi kolaylastirir.

## Baglama

`env` / `envFrom` (baslangicta bir kez) vs volume (dosya; guncelleme pod
yenilenmeden dosyada gorunebilir ama uygulama yeniden okumali).

## Probe'lar

**readiness:** trafikten cek. **liveness:** oldur/yeniden baslat.
**startup:** yavas acilis payi; varken liveness bekler. Ayni endpoint
kullanmak yaygin hata.

## Rollout / undo

Kademeli guncelleme. Bozuk image: yeni pod hazir olmaz, eski kalir.
`rollout undo` geri alir.

## Job / CronJob

Bir kez biten is; `restartPolicy: Never|OnFailure`. Cron: `timeZone`,
`concurrencyPolicy: Forbid`. Migration once Job, sonra Deployment.

## Init container

Ana container'dan once; basarisizsa pod ilerlemez. `Init:0/1` tanisin.

## Request / limit

Request: zamanlama + HPA tabani. Limit bellek: asilirsa OOMKilled. Limit
CPU: throttle, olmez.

## HPA

`requests.cpu` sart. metrics-server sart. Azalma yavas.

## PVC

Pod silinse de veri kalir (RWX/RWO ve StorageClass'a bagli). kind'ta
default provisioner genelde yeter.

## Helm

Sablon + values. Ortama gore `-f values-*.yaml`. `upgrade` / `rollback`
manifest kopyasinin cozemedigi is.
