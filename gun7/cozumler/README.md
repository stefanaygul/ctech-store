# Cozumler — ogrenciye verilmez

## Vaka 1
Girinti: `ports` containers elemaninin altinda olmali (liste elemaniyla ayni
hizada degil, iceride). Hata mesajindaki satir numarasi yeter.

## Vaka 2
`image: "uygulama:1.4.0"` (veya gercek etiket) — tirnak zorunlu; `1.10`
tirnaksız YAML'da `1.1` olur. `describe` Events: ErrImagePull / manifest unknown.

## Vaka 3
Service `selector.app: web` yapin (pod etiketiyle ayni).
`kubectl get endpoints web` dolu olmali. Hata mesaji yok — sessizlik.

## Vaka 4
`DB_PASSWORD` ekleyin (Secret ile daha iyi; atolye icin env yeter):

```yaml
- name: DB_PASSWORD
  value: "demo1234"
```

`kubectl logs <pod> --previous`: "DB_HOST tanimli ama DB_PASSWORD eksik".

## Vaka 5
`apiVersion: apps/v1`. Dogrulama: `kubectl api-resources | grep -i deploy`.
