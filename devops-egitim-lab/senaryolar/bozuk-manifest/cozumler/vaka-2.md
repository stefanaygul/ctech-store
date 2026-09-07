# Vaka 2 - ImagePullBackOff

**Tek cumlelik teshis:** Imaj ozel bir registry projesinden cekiliyor ama pod'da
`imagePullSecrets` tanimli degil.

## Belirti

Pod `ErrImagePull` ile baslar, kisa surede `ImagePullBackOff` durumuna gecer ve orada kalir.
Restart sayaci artmaz; container hic calismadigi icin log da yoktur.

```
NAME                         READY   STATUS             RESTARTS   AGE
vaka2-api-7bcd7c8bdc-h84xc   0/1     ImagePullBackOff   0          2m
```

## Teshis akisinda ipucunun ciktigi adim

**Adim 2 - `describe`.** `logs` bos doner (container hic baslamadi), `exec` calismaz.
Bu vakanin ogrettigi sey: container baslamadiysa `logs` degil `describe` okunur.

```bash
kubectl -n ctech-bozuk describe pod -l app=vaka2-api
```

Events bolumunde:

```
Warning  Failed     kubelet  Failed to pull image "registry.egitim.local:5050/egitim/ozel-arsiv/api:v1": \
  ... unexpected status from HEAD request ... 401 Unauthorized
Warning  Failed     kubelet  Error: ErrImagePull
Warning  Failed     kubelet  Error: ImagePullBackOff
```

> **Egitmen notu.** Hata metni ortama gore degisir. GitLab registry'de kimlik dogrulama
> hatasi `401 Unauthorized` olarak gorunur. Registry adi hic cozulemiyorsa mesaj
> `dial tcp: lookup registry.egitim.local ... server misbehaving` olur. Ikisi de ayni
> teshis akisiyla bulunur; katilimciya "mesajin tam metnini degil, hangi asamada
> takildigini oku" deyin.

## Kok neden

Manifest'te imaj ozel bir projeye isaret ediyor:

```yaml
image: registry.egitim.local:5050/egitim/ozel-arsiv/api:v1
```

ve pod spec'inde `imagePullSecrets` yok. Katilimcinin kendi makinesinde
`docker pull` calisir, cunku `docker login` ile alinmis kimlik bilgisi
`~/.docker/config.json` icindedir. Cluster'in boyle bir dosyasi yoktur.
Klasik "benim makinemde calisiyor" vakasinin registry hali.

## Duzeltme

Iki yol var; ikisini de gosterin.

**1. Pull secret olustur ve pod'a bagla:**

```bash
kubectl -n ctech-bozuk create secret docker-registry registry-kimlik \
  --docker-server=registry.egitim.local:5050 \
  --docker-username=<gitlab-kullanici> \
  --docker-password=<deploy-token-veya-pat>
```

```yaml
    spec:
      imagePullSecrets:
        - name: registry-kimlik
      containers:
        - name: api
          image: registry.egitim.local:5050/egitim/ozel-arsiv/api:v1
```

**2. Kendi projenizin imajini kullanin** (bu ortamda pratik olan):

```yaml
image: registry.egitim.local:5050/egitim/<katilimci>-ctech-store/api:v1
```

## Dogrulama

```bash
kubectl -n ctech-bozuk rollout status deploy/vaka2-api --timeout=60s
```

## Sahada nerede gorulur

Yeni bir namespace acildiginda ya da uygulama baska bir cluster'a tasindiginda
pull secret'in birlikte tasinmamasi. Onlem: pull secret'i ServiceAccount'a baglamak
(`kubectl patch serviceaccount default -p '{"imagePullSecrets":[{"name":"registry-kimlik"}]}'`)
ya da namespace olusturmayi otomatize eden sablona secret'i dahil etmek.
