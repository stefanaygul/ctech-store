# Gün 9 · Modül 4 — Güvenlik kontrollerinin pipeline'a eklenmesi
## Lab: Secret, bağımlılık, imaj, IaC ve dinamik tarama

**Süre:** 45 dk · **Ön koşul:** Modül 3 labı (`GUVENLIK-HARITASI.md` yazılmış)

### Modülden hatırlayın

- Modül 3'te haritaladığınız katmanları şimdi kuruyorsunuz. Sıra önemlidir: **ucuz ve kesin olan önce, build'den önce.**
- Tarama araçları **bulgu üretir, karar vermez.** Kararı politika verir; politikayı Modül 3'te yazdınız.
- `.trivyignore` gibi istisna dosyaları gerekçesiz satır kabul etmez.
- **Bir bulguyu bulmak ile düzeltmek ayrı işlerdir.** Bu labda ikisini de yapacaksınız.

### Ne yapacaksınız

Beş tarama katmanını pipeline'a ekleyecek, her birinin gerçek bir bulgu
ürettiğini görecek ve bulguları düzelteceksiniz. Sonunda pipeline yeşile
dönecek — çünkü sorunlar düzeldi, kapılar gevşetildiği için değil.

### Başlamadan önce

```bash
cd ~/ctech-store
grep -n "PAYMENT_API_KEY" api/src/config.js
grep -n "lodash" api/package.json
grep -n "query(" api/src/routes/products.js | head -3
```

Üç bulgu, üç farklı katman. Hepsi bugün düzelecek.

### Adımlar

#### 1. Secret taraması ekleyin

`.gitlab-ci.yml` içine `guvenlik` aşaması ve şu job'ı ekleyin:

```yaml
guvenlik:sir-taramasi:
  stage: guvenlik
  image:
    name: zricethezav/gitleaks:latest
    entrypoint: [""]
  needs: []
  variables:
    GIT_DEPTH: "0"        # tum gecmis taranmali
  script:
    - gitleaks detect --source="$CI_PROJECT_DIR" --no-banner --redact -v
```

`needs: []` ile bu job diğer her şeyden bağımsız, en başta çalışır.
Saniyeler sürer ve bulduğunda kesinlikle sorun vardır.

`GIT_DEPTH: "0"` kritiktir: sır bugün silinmiş ama geçmişte duruyorsa
sığ klonla göremezsiniz.

İtin ve pipeline'ı izleyin. Beklenen çıktı:

```
Finding:     ...PAYMENT_API_KEY || 'REDACTED'
RuleID:      stripe-access-token
File:        api/src/config.js
WRN leaks found: 1
```

Pipeline kırmızı. **Doğru davranış budur.**

#### 2. Sırrı koddan çıkarın

`api/src/config.js` içindeki gömülü değeri kaldırın; yalnızca ortam
değişkeninden okunsun:

```js
paymentApiKey: process.env.PAYMENT_API_KEY,
```

Değer artık Gün 8'de hazırladığınız `api-gizli` Secret'ından geliyor.
Yerini doğrulayın:

```bash
kubectl -n ctech get secret ctech-api-gizli -o jsonpath='{.data.PAYMENT_API_KEY}' | base64 -d; echo
```

Uygulamanın anahtar olmadan da açılabildiğinden emin olun — yoksa
`ENABLE_DEBUG_ENDPOINTS` gibi ayarların eksikliği pod'u düşürür.

```bash
git commit -am "fix(guvenlik): odeme anahtarini koddan cikar"
git push origin main
```

**Önemli:** Bu commit sırrı *bugünden itibaren* temizler. Geçmişte hâlâ
duruyor ve `GIT_DEPTH: "0"` olduğu için tarama onu bulmaya devam eder.

Gerçek hayatta sırayla şu üçü yapılır:

1. **Anahtarı iptal edin ve yenisini üretin.** Sızmış anahtar sızmıştır;
   git geçmişini temizlemek onu geri getirmez.
2. Kodu düzeltin.
3. Gerekiyorsa geçmişi `git filter-repo` ile temizleyin — ama bu, depoyu
   klonlamış herkesi etkiler.

Bu labda geçmiş temizliği yapmıyoruz; bunun yerine bulguyu gerekçeli
istisnaya alacaksınız (adım 5).

#### 3. Bağımlılık taraması ekleyin

```yaml
guvenlik:bagimlilik:
  stage: guvenlik
  image: aquasec/trivy:0.58.1
  needs: []
  script:
    - trivy fs --scanners vuln --severity HIGH,CRITICAL
      --exit-code 1 --ignorefile .trivyignore
      --skip-dirs node_modules/.cache
      api/
  artifacts:
    when: always
    reports:
      cyclonedx: sbom.json
```

`--scanners vuln` yalnızca güvenlik açıklarına bakar; lisans taramasını
ayrı yönetmek isteyeceksiniz.

Beklenen bulgu: `lodash 4.17.20` içinde komut enjeksiyonu.

#### 4. Bağımlılıkları yükseltin

```bash
cd ~/ctech-store/api
npm audit
npm install lodash@^4.17.21
npm ci
npm test
```

Testler geçiyorsa `package-lock.json` ile birlikte commit edin.

```bash
cd ~/ctech-store
git add api/package.json api/package-lock.json
git commit -m "fix(deps): lodash 4.17.21'e yukselt (CVE-2021-23337)"
```

Yükseltemediğiniz bir bağımlılık olursa: sürüm sabitlemesinin **kim
tarafından** konduğunu bulun. Genelde bir transitive bağımlılıktır ve
`overrides` ile zorlanabilir.

#### 5. Kalan bulguları gerekçe ile kabul edin

`.trivyignore` yazın. **Her satır bir gerekçe, bir sahip ve bir tarih
içermelidir:**

```
# CVE-2024-XXXXX - <paket> <surum>
# Gerekce : Bu kod yolu uygulamada cagrilmiyor; yalnizca <X> aracinin
#           gelistirme bagimliligi olarak geliyor.
# Sahip   : <adiniz>
# Tekrar bak: 2026-12-01
CVE-2024-XXXXX
```

Gerekçesiz satır eklemeyin. Altı ay sonra bu dosyaya bakan kişi, satırın
neden orada olduğunu anlayabilmelidir.

#### 6. İmaj taraması ekleyin

Kaynak temiz olsa bile temel imajınızda açık olabilir.

```yaml
imaj-taramasi:api:
  stage: imaj-taramasi
  image: aquasec/trivy:0.58.1
  needs:
    - build:api
  script:
    - trivy image --severity HIGH,CRITICAL --exit-code 1
      --ignorefile .trivyignore
      "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
```

Bulgu çıkarsa çözüm genelde `Dockerfile` içinde temel imajı güncellemektir:

```dockerfile
RUN apk --no-cache upgrade
```

ya da daha yeni bir temel imaja geçmektir. Gün 3'te bunu zaten eklemiştiniz.

#### 7. IaC taraması ekleyin

Kod ve imaj temiz ama manifestleriniz taranmadı. Ekleyin:

```yaml
guvenlik:iac:
  stage: guvenlik
  image: aquasec/trivy:0.58.1
  needs: []
  script:
    - trivy config --severity HIGH,CRITICAL --exit-code 1 k8s/
    - trivy config --severity HIGH,CRITICAL --exit-code 1 api/Dockerfile
```

Yerel olarak deneyin:

```bash
cd ~/ctech-store
trivy config --severity HIGH,CRITICAL k8s/
```

Beklenen bulgulardan biri:

```
AVD-KSV-0118 (HIGH): deployment api in ctech namespace is using the
default security context, which allows root privileges
```

Düzeltin — pod seviyesinde `securityContext` ekleyin:

```yaml
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        fsGroup: 1000
        seccompProfile:
          type: RuntimeDefault
```

Container seviyesindeki `securityContext` (Gün 8'de yazdığınız
`allowPrivilegeEscalation: false`, `readOnlyRootFilesystem: true`,
`capabilities.drop`) kalsın; ikisi farklı şeyleri kapsar.

Aynı düzeltmeyi Helm chart'ınıza da uygulayın, yoksa GitOps bir sonraki
senkronda eskisini geri getirir.

Tekrar tarayın. `api` bulgusu kapandı ama yenileri göreceksiniz:

```
AVD-KSV-0014 (HIGH): Container 'postgres' ... should set 'readOnlyRootFilesystem' to true
AVD-KSV-0014 (HIGH): Container 'redis'    ... should set 'readOnlyRootFilesystem' to true
AVD-KSV-0014 (HIGH): Container 'web'      ... should set 'readOnlyRootFilesystem' to true
AVD-KSV-0118 (HIGH): container 'veritabani-bekle' ...
```

**Init container'lar da taranır.** Ona da aynı `securityContext`'i ekleyin.

`web` (nginx) salt okunur kök dosya sistemiyle çalışabilir, ama üç yola
yazması gerekir. `emptyDir` ile ayırın:

```yaml
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
          volumeMounts:
            - {name: nginx-cache, mountPath: /var/cache/nginx}
            - {name: nginx-run,   mountPath: /var/run}
            - {name: nginx-conf,  mountPath: /etc/nginx/conf.d}
      volumes:
        - {name: nginx-cache, emptyDir: {}}
        - {name: nginx-run,   emptyDir: {}}
        - {name: nginx-conf,  emptyDir: {}}
```

`postgres` ve `redis` için aynısını yapmak daha fazla iş gerektirir (WAL,
dump ve pid dosyalarının ayrılması). **Burada Modül 3'te yazdığınız politika
devreye girer:** bulguyu düzeltmiyorsanız gerekçeli istisnaya alın.

`.trivyignore` dosyanıza ekleyin:

```
# AVD-KSV-0014 / AVD-KSV-0118 - postgres ve redis
# Etki: Bu iki servis yalnizca kume ici erisime aciktir; NetworkPolicy
# "app: api" disindaki her seyi engelliyor (Gun 8 Modul 3).
# Kalici cozum: yazilan yollarin emptyDir ile ayrilmasi. Is kalemi CTECH-311.
# Sahip: platform ekibi
# Gozden gecirme: 2026-12-01
AVD-KSV-0014
AVD-KSV-0118
```

Bu, kapıyı kapatmak değildir: bulgu kayıtlı, gerekçesi yazılı, sahibi ve
tarihi belli. Fark budur.

#### 8. SBOM üretin

Bir imajda ne olduğunu bilmiyorsanız açık çıktığında etkilenip
etkilenmediğinizi de bilemezsiniz. `build:api` job'ına ekleyin:

```yaml
    - trivy image --format cyclonedx --output sbom-api.json
      "$IMAJ_API:$CI_COMMIT_SHORT_SHA"
```

ve artifact olarak saklayın.

Yerel olarak deneyin:

```bash
trivy image --format cyclonedx --output /tmp/sbom.json ctech/api:v1
python3 -c "import json;d=json.load(open('/tmp/sbom.json'));print(d['bomFormat'],d['specVersion'],'bilesen:',len(d['components']))"
```

Beklenen: `CycloneDX 1.6 bilesen: 300+`.

**Neden değerli:** Log4Shell çıktığında "bizde log4j var mı" sorusuna
saatler içinde değil dakikalar içinde cevap verebilmek içindir.

İmzalama (cosign) bu labın kapsamı dışında ama bir sonraki adımdır:
SBOM ve imajı imzalarsanız, cluster'a yalnızca imzalı imajların girmesini
zorlayabilirsiniz.

#### 9. Build'i güvenlikten sonraya alın

`stages` sıranızı kontrol edin:

```yaml
stages:
  - kur
  - test
  - kalite
  - guvenlik        # build'den ONCE
  - build
  - imaj-taramasi   # build'den SONRA
  - paketle
  - gitops
```

`build:api` ve `build:web` job'larına `needs` ekleyip `guvenlik` job'larını
beklemelerini sağlayın. Zaten reddedilecek bir imajı üretmek için üç dakika
harcamayın.

#### 10. SQL injection'ı düzeltin

SonarQube Gün 5'ten beri bunu bildiriyor. Şimdi düzeltin.

`api/src/routes/products.js` içindeki arama sorgusu:

```js
const sql = `SELECT id, name, price, stock FROM products WHERE name ILIKE '%${q}%' ORDER BY id`;
const result = await db.query(sql);
```

Parametreli hale getirin:

```js
const sql = 'SELECT id, name, price, stock FROM products WHERE name ILIKE $1 ORDER BY id';
const result = await db.query(sql, [`%${q}%`]);
```

Düzeltmeden önce açığın gerçek olduğunu kanıtlayın:

```bash
kubectl -n ctech port-forward svc/ctech-api 3000:3000 &
curl -s "http://localhost:3000/api/products/search?q=aramayok" | head -c 60; echo
curl -s "http://localhost:3000/api/products/search?q=%27%20OR%20%271%27%3D%271" | head -c 120; echo
```

İlk istek `"count":0` döner. İkinci istek **bütün ürünleri** döndürür:

```
{"query":"' OR '1'='1","count":6,"items":[{"id":1,"name":"Mekanik Klavye",...
```

`WHERE` koşulu devre dışı kaldı. Düzelttikten sonra ikinci istek de
`"count":0` döndürmeli — çünkü artık aranan metin, veri olarak işleniyor.

`kill %1` ile port-forward'u kapatın.

#### 11. DAST çalıştırın

Şimdiye kadarki her katman **durağan**dı: kodu, paketi, manifesti okudular.
DAST çalışan uygulamaya istek atar.

Basit bir başlangıç — pipeline'a ekleyin:

```yaml
guvenlik:dast:
  stage: guvenlik
  image: ghcr.io/zaproxy/zaproxy:stable
  needs:
    - build:api
  rules:
    - if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'
  script:
    - zap-baseline.py -t "$DAST_HEDEF_URL" -I -r zap-rapor.html
  artifacts:
    when: always
    paths:
      - zap-rapor.html
```

`-I` bayrağı uyarıları hata saymaz; ilk aşamada **raporlayın, kırmayın**
(Gün 5'teki kademeli benimseme yaklaşımının aynısı).

Ortamınızda ZAP imajı yoksa bir el yordamı DAST yapın:

```bash
curl -s -o /dev/null -w 'x-frame-options: %header{x-frame-options}\n' http://localhost:3000/
curl -s -o /dev/null -w 'sunucu basligi: %header{x-powered-by}\n' http://localhost:3000/
curl -s -X TRACE -o /dev/null -w 'TRACE: %{http_code}\n' http://localhost:3000/
curl -s "http://localhost:3000/api/debug/burn?ms=10" -o /dev/null -w 'debug ucu: %{http_code}\n'
```

**Çalışma kâğıdına yazın:** Bu dört kontrolden hangisini SAST yakalayabilirdi,
hangisini yakalayamazdı? Neden?

#### 12. İtin ve pipeline'ın yeşillendiğini görün

```bash
cd ~/ctech-store
git add -A
git commit -m "fix(guvenlik): sql injection, securityContext ve tarama asamalari"
git push origin main
```

Pipeline'da beş güvenlik job'ının da yeşil olduğunu doğrulayın. Kırmızı
kalan varsa **kapıyı gevşetmeden** düzeltin; gevşetmeniz gerekiyorsa
`.trivyignore` içine gerekçesiyle yazın.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-09/dogrula.sh 4
```

Şunlara cevap verebilmelisiniz:

1. `GIT_DEPTH: "0"` olmasaydı secret taraması neyi kaçırırdı?
2. Sırrı koddan sildiniz. Anahtar artık güvende mi?
3. Trivy `fs`, `image` ve `config` alt komutları hangi farklı katmanlara denk gelir?
4. SBOM'un somut faydası nedir? Bir örnek verin.
5. DAST'ın diğer beş katmanın hiçbirinin yakalayamayacağı bir bulgusu ne olabilir?
6. `.trivyignore` içine gerekçesiz satır eklemek neden yasak?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| gitleaks hiçbir şey bulmuyor | `GIT_DEPTH: "0"` yok, sığ klon taranıyor |
| gitleaks düzeltmeden sonra da buluyor | Sır geçmişte duruyor; gerekçeli istisna yazın |
| Trivy DB indiremiyor | Ağ kısıtı; `TRIVY_DB_REPOSITORY` aynası tanımlayın |
| `trivy config` hiçbir şey bulmuyor | Dizin yolu yanlış ya da dosyalar YAML olarak ayrıştırılamıyor |
| İmaj taraması sonsuz bulgu veriyor | Temel imaj çok eski; `--severity` daraltın ve imajı güncelleyin |
| SQL injection düzeltmesi testleri kırdı | Parametre dizisi sırası yanlış; `$1` birinci elemana denk gelir |

### Bitirdiyseniz

**Gün sonu çıktısı:** Güvenlik kontrolleri gömülü, GitOps ile yönetilen ve
otomatik deploy eden bir teslimat hattınız var.

Yarın son gün: bu sistemin ne yaptığını **görebilir** hale geleceksiniz —
log toplama, metrik, dashboard ve alert.

Erken bitirdiyseniz: `cosign` ile imajınızı imzalayın ve Kyverno ile
"imzasız imaj cluster'a giremez" politikası yazın. Bu, güvenlik zincirinin
son halkasıdır: taradınız, imzaladınız, artık zorluyorsunuz.
