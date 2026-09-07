# Vaka 5 - CrashLoopBackOff

**Tek cumlelik teshis:** `command` alani var olmayan bir dosyayi calistiriyor
(`src/main.js`); dogru giris noktasi `src/index.js`.

## Belirti

Vaka 4 ile ayni yuzey: pod aciliyor, oluyor, yeniden basliyor, `CrashLoopBackOff`.
Fark: bu sefer log **dolu** ve dogrudan sebebi soyluyor.

```
NAME                        READY   STATUS             RESTARTS      AGE
vaka5-api-885bf9554-77q8c   0/1     CrashLoopBackOff   3 (15m ago)   39m
```

## Teshis akisinda ipucunun ciktigi adim

**Adim 3 - `logs`.** Bu vaka, vaka 4 ile yan yana calisildiginda degerlidir:
ayni belirtinin iki farkli kok nedeni var ve ikisi farkli komutla bulunuyor.

```bash
kubectl -n ctech-bozuk logs -l app=vaka5-api --tail=20
```

Gercek cikti:

```
node:internal/modules/cjs/loader:1210
  throw err;
  ^

Error: Cannot find module '/app/src/main.js'
    at Module._resolveFilename (node:internal/modules/cjs/loader:1207:15)
    at Module._load (node:internal/modules/cjs/loader:1038:27)
    at Function.executeUserEntryPoint [as runMain] (node:internal/modules/run_main:164:12)
```

Pod zaten olmusse:

```bash
kubectl -n ctech-bozuk logs <pod-adi> --previous
```

## Kok neden

```yaml
        - name: api
          image: registry.egitim.local:5050/egitim/<katilimci>-ctech-store/api:v1
          command: ["node", "src/main.js"]     # <-- boyle bir dosya yok
```

`command` alani imajdaki `CMD` talimatini tamamen ezer. Dockerfile `CMD ["node", "src/index.js"]`
diyor, manifest bunu gecersiz kiliyor ve yanlis dosyayi isaret ediyor.

Ayni belirtiyi ureten ikinci kok neden: **eksik zorunlu ortam degiskeni.** Gun 9'daki
`v3-bozuk` imaji `FEATURE_FLAGS_URL` yoksa cikis kodu 1 ile durur. Sinifa bu ikinci
varyanti da gosterin; log mesaji farklidir ama teshis akisi aynidir.

## Duzeltme

En temizi: `command` satirini tamamen silin, imajin kendi `CMD` degeri kullanilsin.

```yaml
        - name: api
          image: registry.egitim.local:5050/egitim/<katilimci>-ctech-store/api:v1
          ports:
            - name: http
              containerPort: 3000
```

Gercekten ezmek gerekiyorsa dogrusu:

```yaml
          command: ["node", "src/index.js"]
```

## Dogrulama

```bash
kubectl -n ctech-bozuk rollout status deploy/vaka5-api --timeout=90s
kubectl -n ctech-bozuk logs -l app=vaka5-api --tail=3
# {"level":"info","component":"startup","message":"http server listening",...}
```

## Sahada nerede gorulur

`command` ve `args` alanlarinin karistirilmasi cok yaygindir. Kubernetes'te
`command` = Docker'daki `ENTRYPOINT`, `args` = Docker'daki `CMD`. Bir imajin
girisini degistirmek isteyip `command` yazan ekipler entrypoint'i de ezdiklerini
fark etmez. Onlem: imaj disaridan geliyorsa `command`'a hic dokunmamak,
davranisi ortam degiskeniyle ayarlamak.
