# Cozumler — ogrenciye verilmez

## Senaryo 1
Env pod baslarken bir kez okunur; CM degisince Deployment degismis sayilmaz.
`kubectl rollout restart deployment/web` veya template annotation
(`configmap-ozet`) guncelle.

## Senaryo 2
readiness path `/ready` olmali. Running != Ready. endpoints bos — Gun 7
selector vakasina benzer belirti, farkli neden.

## Senaryo 3
liveness `initialDelaySeconds` / startupProbe toleransli olsun; ya da
`ACILIS_SURESI` dusurulsun. Yanlis probe, yoklugundan kotu.

## Senaryo 4
`describe` -> Last State: Reason=OOMKilled. Limit artir (`256Mi+`) veya
`BELLEK_TUKET_MB` kaldir.

## Senaryo 5
Image yok -> yeni pod ImagePullBackOff; eski pod'lar ayakta.
`kubectl rollout undo deployment/web` veya dogru etiket.
