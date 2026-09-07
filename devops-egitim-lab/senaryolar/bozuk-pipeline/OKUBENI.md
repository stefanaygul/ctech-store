# Bozuk pipeline atolyesi - katilimci notu

Dort vaka var. Her biri **farkli bir hata sinifini** temsil eder. Amac hatayi
duzeltmek degil, **hangi sinifa ait oldugunu dogru soylemek**. Duzeltme ondan sonra gelir.

## Dort sinif

| Sinif | Sorun nerede | Ilk bakilacak yer |
|---|---|---|
| Kod kaynakli | Depodaki kodda | Job'in komut ciktisi |
| Pipeline konfigurasyonu | `.gitlab-ci.yml` icinde | Job'lar arasi gecis, artifact ve `needs` |
| Arac uyumsuzlugu | Job image'i ile yerel ortam arasinda | Surum satirlari (`node --version`, `npm --version`) |
| Altyapi | Runner, disk, ag, registry | Runner durumu, `df -h`, ag erisimi |

## Calisma yontemi

Her vaka icin sirasiyla:

1. Vakayi uygulayin ve pipeline'i calistirin.
2. Log'u **sondan basa** okuyun. Ilk kirmizi satir cogu zaman gercek sebep degildir.
3. Su uc soruyu yanitlayin:
   - Hata hangi job'da, hangi komutta cikti?
   - Ayni komut yerel makinede calisiyor mu?
   - Bir onceki basarili pipeline'dan bu yana ne degisti?
4. Sinifi yazin, sonra duzeltin.

```bash
KATILIMCI=<kullanici-adiniz>
./senaryolar/bozuk-pipeline/uygula.sh --vaka 1 --repo ~/ctech-store
cd ~/ctech-store && git add -A && git commit -m "vaka 1" && git push
```

Vakayi bitirince geri alin:

```bash
./senaryolar/bozuk-pipeline/uygula.sh --geri-al --repo ~/ctech-store
```

## Vaka 4 hakkinda

Vaka 4 altyapi sinifindandir ve tek bir dosya degisikligiyle tam olarak canlandirilamaz.
Uygulanan degisiklik yalnizca belirtiyi uretir. Asil malzeme
`vaka-4/pipeline-log.txt` icindeki iki gercek log ciktisidir; onlari okuyup teshis edin.

## Kurallar

- `cozumler/` klasorune bakmayin. Orasi egitmen icindir.
- Her vaka icin sureniz yaklasik 10 dakika.
- Sinifi yanlis soylemek normaldir; onemli olan neye bakarak karar verdiginizi anlatabilmek.
