# Gün 5 · Modül 2 — SonarQube kurulumu ve kavramlar
## Lab: SonarQube kurulumu ve tipik yapılandırma sorunlarının çözümü

**Süre:** 40 dk · **Ön koşul:** Lab 1

### Modülden hatırlayın

- Statik analiz **kodu çalıştırmadan** okur. Yakaladığı: null referans riski,
  kaynak sızıntısı, güvenlik açığı kalıpları, kod kokusu, kopya kod.
  Yakalayamadığı: iş kuralı hataları, performans sorunları, entegrasyon hataları.
- SonarQube dört bileşendir: sunucu, veritabanı, scanner (istemci) ve dil analizörleri.
- Metrikler: bug, vulnerability, security hotspot, code smell, duplication,
  cognitive complexity, technical debt.
- Issue yaşam döngüsü: **confirm** (gerçek, düzeltilecek), **resolve** (düzeltildi),
  **false positive** (araç yanıldı), **won't fix** (gerçek ama kabul edildi).
  Son iki karar **gerekçe ister** ve kim verdiği kayıtlıdır.

### Ne yapacaksınız

Kod tabanını SonarQube ile analiz edecek, bulguları okuyacak ve hangisinin
gerçek sorun olduğunu ayırt edeceksiniz. Uygulamada bilerek bırakılmış
sorunlar var; onları bulmak bu labın işi.

Yol boyunca en sık karşılaşılan üç yapılandırma sorununu de göreceksiniz.

### Başlamadan önce

```bash
curl -fsS http://sonar.egitim.local:9000/api/system/status
```

Beklenen çıktı:

```json
{"id":"...","version":"10.6.0.92116","status":"UP"}
```

### Adımlar

#### 1. SonarQube'da proje oluşturun (5 dk)

Tarayıcıda `http://sonar.egitim.local:9000` açın ve giriş yapın.

1. **Projects > Create Project > Manually**
2. Project display name: `<KATILIMCI>-ctech-store`
3. Project key: **aşağıdaki adımda bulacağınız değer**
4. Main branch name: `main`

**Key'i tahmin etmeyin.** Pipeline'ın kullanacağı değeri öğrenin:

```bash
cd ~/ctech-store
echo "egitim-<KATILIMCI>-ctech-store" | tr '[:upper:]' '[:lower:]'
```

GitLab `$CI_PROJECT_PATH_SLUG` değişkenini `egitim/<katilimci>-ctech-store`
yolundan üretir: bölü işareti tireye döner, harfler küçülür.

Emin olmak için pipeline'a bir satır ekleyip çıktıya bakabilirsiniz;
adım 4'te bunu yapacağız.

5. **Set up > Locally**, token üretin ve kopyalayın.

#### 2. Token ve adresi GitLab'a değişken olarak ekleyin (5 dk)

GitLab projenizde **Settings > CI/CD > Variables**:

| Key | Value | Masked |
|---|---|---|
| `SONAR_TOKEN` | SonarQube'dan aldığınız token | **evet** |
| `SONAR_HOST_URL` | `http://sonar.egitim.local:9000` | hayır |

Token'ı maskeli yapmayı unutmayın; aksi halde her pipeline log'unda görünür.

#### 3. Analiz ayar dosyasını inceleyin (3 dk)

```bash
cat api/sonar-project.properties
```

```properties
sonar.projectKey=ctech-store
sonar.sources=src
sonar.tests=test
sonar.sourceEncoding=UTF-8
sonar.javascript.lcov.reportPaths=coverage/lcov.info
sonar.exclusions=node_modules/**,coverage/**,reports/**
```

`projectKey` değerini pipeline'dan geçireceğiz; dosyadaki değer yedek kalır.

`lcov.reportPaths` satırı olmadan coverage yüzde 0 görünür. En sık
karşılaşılan ikinci yapılandırma sorunu budur.

#### 4. Analiz job'unu ekleyin (10 dk)

`.gitlab-ci.yml` içinde `stages` listesine `kalite` ekleyin (test'ten sonra,
build'den önce) ve şu job'u yazın:

```yaml
kalite:sonarqube:
  stage: kalite
  image: sonarsource/sonar-scanner-cli:11
  needs:
    - test:birim
  variables:
    SONAR_USER_HOME: "$CI_PROJECT_DIR/.sonar"
  cache:
    key: "sonar-$CI_PROJECT_ID"
    paths:
      - .sonar/cache
  script:
    - 'echo "projectKey olacak deger: $CI_PROJECT_PATH_SLUG"'
    - cd api
    - sonar-scanner
      -Dsonar.host.url="$SONAR_HOST_URL"
      -Dsonar.token="$SONAR_TOKEN"
      -Dsonar.projectKey="$CI_PROJECT_PATH_SLUG"
      -Dsonar.projectName="$CI_PROJECT_NAME"
      -Dsonar.javascript.lcov.reportPaths=coverage/lcov.info
      -Dsonar.qualitygate.wait=false
```

Global `variables` bloğuna ekleyin:

```yaml
  GIT_DEPTH: "0"
```

SonarQube "yeni kod" hesabını yapabilmek için **tam git geçmişine** ihtiyaç
duyar. Varsayılan sığ klon bu hesabı bozar. En sık karşılaşılan üçüncü
yapılandırma sorunu budur.

`qualitygate.wait=false` şu an bilinçli: önce bulguları görelim.

```bash
git add .gitlab-ci.yml
git commit -m "ci: sonarqube analizi"
git push
```

İlk satırdaki `projectKey olacak deger:` çıktısına bakın. SonarQube'da
oluşturduğunuz key ile aynı mı? Değilse SonarQube'daki projeyi silip
doğru key ile yeniden oluşturun.

Job başarılı bittiğinde log'un sonunda:

```
ANALYSIS SUCCESSFUL, you can find the results at: http://sonar.egitim.local:9000/dashboard?id=...
```

#### 5. Bulguları okuyun ve sınıflandırın (12 dk)

SonarQube'da projenizi açın, **Issues** sekmesine geçin.

Uygulamada bilerek bırakılmış **beş** bulgu var. Bulun:

| # | Ne aranacak | İpucu |
|---|---|---|
| 1 | SQL injection | `products.js`, arama uç noktası |
| 2 | Cognitive complexity | `orders.js`, sipariş oluşturma |
| 3 | Duplicated blocks | İki dosyada aynı doğrulama bloğu |
| 4 | Duplicate string literal | Aynı metin dörtten fazla |
| 5 | Unused variable | Atanmış ama kullanılmamış |

Her bulgu için **Why is this an issue?** bağlantısını açın ve okuyun.

Şimdi karar verin. Her bulgu için tabloya yazın:

| Bulgu | Karar | Gerekçe |
|---|---|---|
| SQL injection | confirm / false positive / won't fix | |
| Cognitive complexity | | |
| Duplicated blocks | | |
| Duplicate string literal | | |
| Unused variable | | |

**Statik analiz araçlarının yanıltması normaldir.** Önemli olan hepsini
düzeltmek değil, hangisinin önemli olduğunu ayırt edebilmek ve kararı
gerekçelendirmektir.

Bir bulguyu SonarQube arayüzünde **won't fix** olarak işaretleyin ve
yorum ekleyin. Kararın kim tarafından, ne zaman, hangi gerekçeyle verildiği
kayıtlı olmalı.

#### 6. SQL injection'ı kanıtlayın (5 dk)

Bu bulgu teorik değil. Compose yığınınız kapalıysa kaldırın:

```bash
cd ~/ctech-store && docker compose up -d
```

Normal arama:

```bash
curl -s 'http://localhost:3000/api/products/search?q=Klavye' \
  | python3 -c "import sys,json;print('bulunan:', json.load(sys.stdin)['count'])"
```

Enjeksiyon:

```bash
curl -s -G http://localhost:3000/api/products/search \
  --data-urlencode "q=' OR '1'='1" \
  | python3 -c "import sys,json;print('bulunan:', json.load(sys.stdin)['count'])"
```

Gerçek çıktı:

```
bulunan: 1
bulunan: 5
```

Başka bir tablodan veri çekin:

```bash
curl -s -G http://localhost:3000/api/products/search \
  --data-urlencode "q=' UNION SELECT id, customer, total, 0 FROM orders --" \
  | python3 -m json.tool | head -12
```

Gerçek çıktı:

```json
{
    "query": "' UNION SELECT id, customer, total, 0 FROM orders --",
    "count": 6,
    "items": [
        {
            "id": 1,
            "name": "Ayse Yilmaz",
            "price": "4557.60",
            "stock": 0
        },
```

Ürün listesinde bir müşteri adı görünüyor. Sipariş tablosu dışarı sızdı.

Bu bulguyu **bugün düzeltmeyin**; Gün 9 Modül 4'te ele alacağız.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-05/dogrula.sh 2
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| "You're not authorized to run analysis" | Token yanlış ya da süresi dolmuş | Yeni token üretip değişkeni güncelleyin |
| "Project not found" | projectKey uyuşmuyor | Job log'undaki `$CI_PROJECT_PATH_SLUG` değerine bakın |
| Coverage yüzde 0 görünüyor | lcov raporu bulunamadı | `test:birim` artifact'ini ve `lcov.reportPaths` satırını kontrol edin |
| New Code bölümü boş | Sığ klon | `GIT_DEPTH: "0"` ekleyin |
| Analiz çok yavaş | Sonar önbelleği boş | İlk çalıştırmada normaldir |
| `Connection refused` | SonarQube ayakta değil | Eğitmene haber verin |
| Enjeksiyon 500 dönüyor | Compose yığını kapalı | `docker compose up -d` |

### Bitirdiyseniz

- **Rules** bölümünden `javascript:S3649` kuralını bulun. Tam olarak neyi arıyor?
- `sonar.exclusions` değerine `src/routes/debug.js` ekleyip analizi tekrarlayın.
  Bulgu sayısı ne oldu? Hariç tutmanın tehlikesi ne?
- **Activity** sekmesinden analiz geçmişine bakın. Sonraki günlerde bu grafiğin
  nasıl değiştiğini izleyeceksiniz.
- **Security Hotspots** sekmesini açın. Vulnerability ile hotspot arasındaki
  fark ne? Hotspot neden "review" gerektiriyor?
