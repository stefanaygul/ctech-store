# Bozuk manifest atolyesi - katilimci notu

Bes vaka var. Her biri farkli bir belirti uretir. Sirayla ilerleyin; zorluk artiyor.

## Calisma yontemi

Her vaka icin **once teshis, sonra duzeltme**. Duzeltmeden once su dort adimi
sirayla uygulayin ve her adimda ne gordugunuzu bir kagida yazin:

```
1. kubectl -n ctech-bozuk get pods
2. kubectl -n ctech-bozuk describe pod <pod-adi>
3. kubectl -n ctech-bozuk logs <pod-adi>          # gerekirse --previous
4. kubectl -n ctech-bozuk exec -it <pod-adi> -- sh
```

Ipucunun hangi adimda ortaya ciktigini not edin. Atolyenin asil ogrettigi sey budur:
**hangi belirtide hangi komuta bakilir.**

## Vakayi uygulama

```bash
KATILIMCI=<kullanici-adiniz>   # ornek: katilimci01
sed "s|KATILIMCI|${KATILIMCI}|g" senaryolar/bozuk-manifest/vaka-1/bozuk.yaml | kubectl apply -f -
```

## Vakayi kaldirma

```bash
sed "s|KATILIMCI|${KATILIMCI}|g" senaryolar/bozuk-manifest/vaka-1/bozuk.yaml | kubectl delete -f - --ignore-not-found
```

Hepsini birden temizlemek icin:

```bash
kubectl delete namespace ctech-bozuk
```

## Kurallar

- Cozum dosyalarina bakmayin. `senaryolar/bozuk-manifest/cozumler/` egitmen icindir.
- Duzeltmeyi `bozuk.yaml` uzerinde yapin, yeni dosya yazmayin.
- Her vaka icin sureniz yaklasik 10 dakika. Takilirsaniz egitmenden ipucu isteyin.
