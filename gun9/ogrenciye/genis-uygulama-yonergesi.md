# Genis uygulama: GitOps akisini uctan uca kurmak (45 dk)

Her adimdan sonra sohbete "tamam" yazin.

## Adim 1 - Dagitim repo'su (6 dk)
Bos bir repo acin (`gitops-config`). Icine:
```
chart/                 # egitmenin verdigi chart (Gun 8)
ortamlar/test/values.yaml    ortamlar/test/surum.yaml
ortamlar/uretim/values.yaml  ortamlar/uretim/surum.yaml
uygulamalar/web-test.yaml    uygulamalar/web-uretim.yaml
```
Ilk commit'i atin, push edin.

## Adim 2 - Ajan kurulumu (6 dk)
```
kubectl create ns argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.2.1/manifests/install.yaml
kubectl -n argocd get pods -w            # hepsi Running olana kadar
kubectl -n argocd port-forward svc/argocd-server 8083:443
```
https://localhost:8083 — admin, parola: `kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d`

## Adim 3 - Repo baglama ve ilk senkronizasyon (5 dk)
Repo private ise kimlik verin (Settings > Repositories > Connect repo, ya da etiketli Secret). Sonra:
```
kubectl apply -f uygulamalar/web-test.yaml
kubectl get pods -n test
```
Ajanin repoyu okudugunu ve test ortamini **kendiliginden** kurdugunu dogrulayin.

## Adim 4 - Drift testi (5 dk) — ATLAMAYIN
```
kubectl scale deployment/web -n test --replicas=5
kubectl get deploy web -n test -w
```
Bekleyin. Ajanin geri aldigini gorun.

## Adim 5 - Pipeline baglantisi (7 dk)
Uygulama reposundaki pipeline'a, dagitim reposundaki `ortamlar/test/surum.yaml` dosyasini guncelleyen bir job ekleyin (egitmen ornegi: `ci-adimlar/adim-2-gitops.yml`, job `gitops-guncelle`). Pipeline'in artik cluster'a hic baglanmadigini fark edin.

## Adim 6 - Yeni surum (6 dk)
Uygulamada kucuk bir degisiklik yapip push edin. Zinciri izleyin: pipeline -> surum.yaml commit'i -> ajan -> test'te yeni pod'lar.

## Adim 7 - Uretime promosyon (5 dk)
`test/surum.yaml` icerigini `uretim/surum.yaml`'a tasiyan bir merge request acin. Onaylayin. Ajanin uretime uyguladigini gorun.

## Adim 8 - Politika (7 dk)
Root calistirmayi yasaklayan politikayi (egitmen: `guvenlik/04-politika-root-yasak-zorla.yaml`) uygulayin. Root ile calisan bir manifest (`05-root-pod.yaml`) deneyin; reddedilsin.

## Kapanis sorusu
Bu akista uretime cikmak icin kimin cluster erisimine ihtiyaci var?
