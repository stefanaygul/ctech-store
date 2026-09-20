# Senaryo 4 - Cozum

**Belirti:** Analiz job'i her seferinde JRE ve scanner motorunu bastan
indiriyor.

**Kok neden:** `sonar-analiz` job'inda `SONAR_USER_HOME` ve `cache` tanimi
yok. Scanner indirdigi her seyi container'in `/root/.sonar` dizinine yazar;
job bitince o dizin yok olur.

**Logda aranacak:**

```
[INFO]  Bootstrapper: No Cache found for JRE
[INFO]  Bootstrapper: Downloaded JRE to /root/.sonar/cache/.../OpenJDK21U-jre_aarch64_linux_hotspot_21.0.11_10.tar.gz
```

Dogru kosuda ayni yerde `Using JRE from the cache` yaziyor ve yol
`/builds/root/ci-demo-atolye/.sonar/cache/...` - proje dizini altinda,
GitLab cache'inin gorebildigi yerde.

**Olculen sureler (bu ortam, 2026-09-10):**

| Durum | sonar-analiz suresi |
|---|---|
| Cache yok, 1. kosu | 20 sn |
| Cache yok, 2. kosu | 20 sn |
| Cache var | 19-20 sn |

**Fark yok - ve bunu sinifta soylemek gerekiyor.** SonarQube bu makinede
calisiyor; 50 MB'lik JRE loopback'ten bir saniyede iniyor. Cache'in sakladigi
sey (JRE + scanner motoru + dil eklentileri, toplam ~100 MB) uzak bir
SonarQube sunucusundan her job'da inince 20 saniye dakikalara donusur; yavas
bir hatta analiz job'inin kendisinden uzun surer. Gun 4'teki npm cache
demosuyla ayni ders: cache'in degeri, indirilen seyin buyuklugu ile hattin
hizinin oranidir.

**Duzeltilmis hal:**

```yaml
  variables:
    SONAR_USER_HOME: "$CI_PROJECT_DIR/.sonar"
  cache:
    key: sonar-scanner
    paths:
      - .sonar/cache/
```

Iki parca birlikte gerekir: `SONAR_USER_HOME` indirmeyi proje dizinine
tasir, `cache` o dizini job'lar arasinda saklar. Biri olmadan digeri ise
yaramaz.
