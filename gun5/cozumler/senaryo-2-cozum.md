# Senaryo 2 - Cozum

**Belirti:** SonarQube'da coverage %0. Testler kosuyor, jest %75 diyor, GitLab
job listesinde %75 gorunuyor; SonarQube 0.

**Kok neden:** `sonar-project.properties` icinde
`sonar.javascript.lcov.reportPaths=coverage/lcov-report/lcov.info` - dosya
`coverage/lcov.info`'da. Scanner bulamadigi raporu **hata saymaz**, uyari
basar ve devam eder.

**Tek cumle:** Coverage'i olcen jest, raporlayan SonarQube; aradaki dosya
yolu koparsa ikisi de kendince hakli, sonuc yanlis.

**Logda aranacak:**

```
No LCOV files were found using coverage/lcov-report/lcov.info
[WARN]  No coverage information will be saved because all LCOV files cannot be found.
```

WARN seviyesi - job yesil. Bu yuzden gozden kacar.

**Duzeltilmis hal:**

```
sonar.javascript.lcov.reportPaths=coverage/lcov.info
```

**Sinifta vurgulanacak:** Iki kaynak ayni seyi soylemiyorsa (GitLab %75,
SonarQube %0) hata her zaman aradaki aktarimdadir. Test job'inda `coverage/`
dizinini artifact olarak yayinlayip Browse ile icine bakmak teshisi bir
dakikaya indirir.
