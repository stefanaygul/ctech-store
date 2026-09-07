# ctech-config

Ctech Store'un **konfigurasyon deposu**. Uygulama kaynagi burada degil,
`<katilimci>-ctech-store` deposundadir.

## Neden ayri depo

- Uygulama deposu **ne calisacagini**, konfigurasyon deposu **nerede ve nasil
  calisacagini** anlatir. Ikisinin yasam dongusu farklidir.
- Dagitim yetkisi ile kod yazma yetkisi ayrilir.
- Cluster'in su anki hedef durumu tek bir yerde, git gecmisiyle birlikte durur.
  "Dun aksam ne dagitildi" sorusunun cevabi `git log`'dur.

## Yapi

```
ctech-config/
  argocd/
    uygulama.yaml        # Argo CD Application tanimi
  uretim/                # Argo CD'nin izledigi dizin (Helm chart)
    Chart.yaml
    values.yaml          # imaj etiketleri BURADA; pipeline gunceller
    templates/
```

## Kim neyi degistirir

| Degisiklik | Kim yapar | Nasil |
|---|---|---|
| Imaj etiketi (yeni surum) | Uygulama deposunun pipeline'i | `gitops:etiket-guncelle` job'i commit atar |
| Replica sayisi, kaynak limiti | Insan | merge request |
| Yeni ortam degiskeni | Insan | merge request |
| Sir degerleri | Kimse | Depoda tutulmaz; cluster'daki Secret'tan gelir |

## Elle dagitim yapilmaz

`kubectl apply` ya da `helm upgrade` komutunu bu ortamda **calistirmayin**.
Argo CD `selfHeal: true` ile calisiyor; elle yaptiginiz degisikligi birkac saniye
icinde geri alir. Degistirmek istediginiz sey bu depodadir.

## Durum

```bash
kubectl -n argocd get application ctech-uretim
argocd app get ctech-uretim
argocd app history ctech-uretim
```

## Geri alma

```bash
# Son basarili surume don
argocd app rollback ctech-uretim

# Ya da git ile (tercih edilen: iz birakir)
git revert <commit>
git push
```

## Sırlar

Bu depoya **sır girmez**. Sır yönetimi kararı ve geçiş planı için
[`uretim/README.md`](uretim/README.md) dosyasına bakın.

Özet: External Secrets Operator seçildi; geçiş tamamlanana kadar
`ctech-api-gizli` Secret'ı cluster'da elle tutulur ve Argo CD tarafından
`Prune=false` ile korunur.
