# Vaka 4 - OOMKilled

**Tek cumlelik teshis:** Bellek limiti 24Mi; uygulama acilirken bunun ustune ciktigi icin
cekirdek container'i olduruyor.

## Belirti

Pod aciliyor, birkac saniye sonra oluyor, yeniden basliyor. Restart sayaci artiyor ve
sonunda `CrashLoopBackOff`. Yuzeyden bakildiginda vaka 5 ile ayni gorunur; ayirt edici
bilgi cikis kodundadir.

```
NAME                         READY   STATUS             RESTARTS      AGE
vaka4-api-7c4d8bc5fc-mznz8   0/1     CrashLoopBackOff   3 (15m ago)   39m
```

## Teshis akisinda ipucunun ciktigi adim

**Adim 2 - `describe`**, ozellikle `Last State` blogu. `logs --previous` ciktisi
cogu zaman bos ya da yarim kalir; cunku surec kendi hatasiyla degil disaridan olduruldu.
Katilimciya sunu ogretin: **log bos ama restart varsa cikis koduna bakilir.**

```bash
kubectl -n ctech-bozuk describe pod -l app=vaka4-api
```

```
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
```

Kisa yol:

```bash
kubectl -n ctech-bozuk get pod -l app=vaka4-api \
  -o jsonpath='{.items[0].status.containerStatuses[0].lastState.terminated.reason}'
# OOMKilled
```

`137 = 128 + 9`, yani SIGKILL. Uygulama kendi kendine cikmadi, oldurudu.

## Kok neden

```yaml
          resources:
            requests:
              memory: 16Mi
            limits:
              memory: 24Mi     # <-- Node.js sureci acilista bunun ustune cikiyor
```

Node.js uygulamasi bos haldeyken bile yaklasik 30-40 MiB RSS kullanir. 24Mi limiti
acilisi bile tamamlatmaz.

## Duzeltme

Once gercek kullanimi olcun, sonra limit verin:

```bash
kubectl -n ctech-bozuk top pod -l app=vaka4-api
```

Bu uygulama icin makul degerler:

```yaml
          resources:
            requests:
              cpu: 50m
              memory: 96Mi
            limits:
              cpu: 500m
              memory: 256Mi
```

Kural: `requests` normal calisma degeri, `limits` tepe degerin ustu. Limit'i request'e
esitlemek pod'u Guaranteed QoS sinifina sokar ama en ufak sicramada OOM riski yaratir.

## Dogrulama

```bash
kubectl -n ctech-bozuk rollout status deploy/vaka4-api --timeout=90s
kubectl -n ctech-bozuk get pod -l app=vaka4-api   # RESTARTS artmamali
```

## Sahada nerede gorulur

Limitler tahminle yazildiginda. Ozellikle JVM ve Node.js gibi calisma zamanlari
container limitini kendiliginden gormedigi durumlarda. Onlem: limitleri olcumle
belirlemek, `kubectl top` ve Prometheus `container_memory_working_set_bytes` metrigine
bakmak, VerticalPodAutoscaler'i oneri modunda kullanmak.
