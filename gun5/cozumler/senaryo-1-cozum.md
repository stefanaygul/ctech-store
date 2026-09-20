# Senaryo 1 - Cozum

**Belirti:** Pipeline yesil; SonarQube'da proje kirmizi (gate ERROR: yeni kod
coverage %0, 3 yeni ihlal). Kimse durmuyor.

**Kok neden:** `sonar-analiz` job'inda `-Dsonar.qualitygate.wait=true` yok.
Scanner raporu yukler ve 0 ile cikar; gate sonucu sunucuda hesaplanir ama
pipeline onu hic sormaz.

**Tek cumle:** Analiz yapmak ile analize gore durmak ayri iki karardir; ikincisi
acikca yazilmazsa yoktur.

**Logda aranacak:** Dogru koşuda su iki satir var, senaryo-1'de **yok**:

```
------------- Check Quality Gate status
Waiting for the analysis report to be processed (max 300s)
```

Senaryo-1 logu `ANALYSIS SUCCESSFUL` ile bitiyor - analiz basarili, evet;
ama sonucu okuyan yok.

**Duzeltilmis hal:**

```yaml
    - sonar-scanner-npm -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
```

**Sinifta vurgulanacak:** Bu senaryo en tehlikelisi cunku hicbir sey kirmizi
degil. Ekipler aylarca "gate'imiz var" diye yasar. Kontrol sorusu: "Gate en son
ne zaman bir seyi durdurdu?" Cevap "hic" ise gate yoktur.
