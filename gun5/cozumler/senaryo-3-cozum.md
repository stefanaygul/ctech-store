# Senaryo 3 - Cozum

**Belirti (bu ortamda olculen):** Analiz yesil, uyari yok; ama degisen
dosyalar icin blame basarisiz (`0/1 source files have been analyzed`).
SonarQube'un Code sekmesinde yeni satirlarin yazari ve tarihi yok; sunucu
eski blame verisini tasimaya devam ediyor.

**Kok neden:** `GIT_DEPTH: 1` (ve `GIT_STRATEGY: clone`): her job tek
commit'lik sig (shallow) klon aliyor. Git gecmisi olmayinca SonarQube blame
calistiramiyor.

**Tek cumle:** SonarQube "yeni kod" ve "kim yazdi" sorularini git
gecmisinden cevaplar; gecmis yoksa cevap yoktur.

**Logda aranacak:** SonarQube yalnizca son analizden beri degisen dosyalari
blame'ler. Senaryo-3'te `src/toplam.js` degisti; log soyle:

```
SCM Publisher 1 source file to be analyzed
SCM Publisher 0/1 source files have been analyzed (done) | time=3ms
```

**0/1** - blame denendi, sessizce basarisiz oldu. Dogru kosuda (`GIT_DEPTH: 0`)
ayni satir `1/1 source file have been analyzed | time=98ms`. Uyari yok, hata
yok, job yesil; SonarQube 26 sig klonu sessizce atliyor. Teshis, bir sayiyi
okumayi gerektiriyor.

Kaynak dosya degismemisse bu satirlar hic cikmaz (blame'lenecek dosya yok);
senaryoyu gosterirken `src/` altinda bir seyi degistirip push edin.

**Prompt'taki belirtiye not:** "Ayni bulgu her merge request'te tekrar
cikiyor" belirtisi MR analizine aittir (Developer Edition ve ustu). Orada sig
klon merge-base'i bulamaz, MR'daki butun dosyalar "yeni" sayilir ve eski
bulgular her MR'da yeniden raporlanir. Community Edition'da MR analizi
olmadigi icin bu ortamda gosterilebilen belirti blame'in kaybolmasidir; kok
neden ve duzeltme ayni.

**Duzeltilmis hal:**

```yaml
variables:
  GIT_DEPTH: 0
```

`GIT_STRATEGY: clone` kalabilir; sorun o degil.

**Sinifta vurgulanacak:** Runner'in kalici calisma dizini bu hatayi
gizleyebilir - diskte eski bir tam klon duruyorsa `depth=1` fetch'i onu sig
yapmaz (bu ortamda olculdu; senaryo bu yuzden `GIT_STRATEGY: clone` ile temiz
klon aliyor). Ayni pipeline paylasimli bir runner filosuna gidince her job
taze klondur ve hata orada ortaya cikar. "Bizde calisiyordu" cumlesinin CI
versiyonu.

