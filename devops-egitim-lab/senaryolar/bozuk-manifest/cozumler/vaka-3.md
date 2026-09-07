# Vaka 3 - Service ayakta ama yanit yok

**Tek cumlelik teshis:** Service'in selector'i `surum: v2` ariyor, pod'larin etiketi
`surum: v1`; bu yuzden Service'in hicbir endpoint'i yok.

## Belirti

Pod'lar `Running` ve `1/1 READY`. Service var, ClusterIP atanmis. Ama servise yapilan
istek zaman asimina dusuyor ya da "connection refused" veriyor.

```
NAME                         READY   STATUS    RESTARTS   AGE
vaka3-api-6d96b4f7c5-b7rz9   1/1     Running   0          3m
vaka3-api-6d96b4f7c5-qjcp8   1/1     Running   0          3m
```

Bu vaka katilimcilari en cok yanlis yone iten vakadir: her sey saglikli gorundugu icin
uygulamada hata ararlar.

## Teshis akisinda ipucunun ciktigi adim

**Adim 1'in devami - `get` ama pod'a degil endpoint'e bakarak.**
`describe pod` ve `logs` tertemiz cikar; ipucu orada yok.

```bash
kubectl -n ctech-bozuk get endpointslice -l kubernetes.io/service-name=vaka3-api
```

Gercek cikti:

```
NAME              ADDRESSTYPE   PORTS   ENDPOINTS   AGE
vaka3-api-abcde   IPv4          <unset> <unset>     3m
```

`ENDPOINTS` bos. Ayni sonucu `kubectl -n ctech-bozuk describe svc vaka3-api` ciktisindaki
`Endpoints: <none>` satirindan da gorursunuz.

Ogretilecek kural: **Service calismiyorsa once endpoint'e bakilir.** Endpoint bossa sorun
uygulamada degil, etiket eslesmesindedir.

## Kok neden

```yaml
# Deployment -> pod etiketleri
      labels:
        app: vaka3-api
        surum: v1
---
# Service -> selector
spec:
  selector:
    app: vaka3-api
    surum: v2          # <-- pod'larda boyle bir etiket yok
```

Service'in selector'i **tum** etiketlerin eslesmesini ister. Bir tanesi tutmazsa
endpoint listesi bos kalir. Kubernetes bunu hata olarak bildirmez; bos bir kume
gecerli bir durumdur.

## Duzeltme

Service selector'undan `surum: v2` satirini kaldirin ya da `v1` yapin:

```yaml
spec:
  selector:
    app: vaka3-api
    surum: v1
```

## Dogrulama

```bash
kubectl -n ctech-bozuk get endpointslice -l kubernetes.io/service-name=vaka3-api \
  -o jsonpath='{.items[*].endpoints[*].addresses}'
# iki IP adresi gormelisiniz

kubectl -n ctech-bozuk run kontrol --rm -i --restart=Never \
  --image=curlimages/curl:8.10.1 -- curl -s http://vaka3-api:3000/health
```

## Sahada nerede gorulur

Canary ya da blue-green dagitiminda surum etiketi eklenip Service guncellenmeyince,
ya da tam tersi. Onlem: selector'lari elle yazmak yerine Helm/Kustomize sablonundan
uretmek; `kubectl get endpoints` kontrolunu deploy sonrasi otomatik kosturmak.
