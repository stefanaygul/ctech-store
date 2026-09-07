# Gün 9 · Modül 3 — DevSecOps kavramlar ve güvenli yaşam döngüsü
## Lab: Altı güvenlik katmanının haritalanması ve bulgu politikası

**Süre:** 25 dk · **Ön koşul:** Modül 2 labı

### Modülden hatırlayın

- **Shift-left**: güvenlik kontrolünü sürecin sonuna değil, mümkün olan en erken noktaya koymak. Erken bulunan bulgunun düzeltme maliyeti kat kat düşüktür.
- Güvenlik tek bir tarama değil, **katmanlardır**. Her katman farklı bir sınıf bulgu yakalar ve hiçbiri diğerinin yerini tutmaz.
- **STRIDE** tehdit modelleme çerçevesidir: Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege.
- **Her bulgu düzeltilmez.** Düzeltilmeyen bulgu için gerekçe, sahip ve son tarih yazılır. Yazılmayan istisna, unutulan istisnadır.
- Kırmızı bir kapı, kimsenin bakmadığı bir kapıdan iyidir; ama **sürekli kırmızı** olan kapı da kapatılır. Politika bu dengeyi kurar.

### Ne yapacaksınız

Bu modülde kod yazmıyorsunuz. Kendi pipeline'ınızın güvenlik haritasını
çıkaracak, bir tehdit modeli tablosu dolduracak ve ekibinizin bulgu
politikasını yazacaksınız. Çıktı bir belgedir ve Modül 4'te uygulayacağınız
kontrollerin gerekçesini oluşturur.

### Başlamadan önce

```bash
cd ~/ctech-store
python3 -c "import yaml;print(yaml.safe_load(open('.gitlab-ci.yml'))['stages'])"
```

Bugünkü pipeline aşamalarınızı görün. Şu an içinde kaç güvenlik kontrolü var?

### Adımlar

#### 1. Katman haritasını çıkarın

`GUVENLIK-HARITASI.md` dosyası açın ve tabloyu **kendi pipeline'ınıza göre**
doldurun. "Şu an" sütununa bugün gerçekten olanı yazın, "hedef" sütununa
Modül 4 sonunda olacak olanı.

| # | Katman | Ne yakalar | Ne yakalamaz | Araç | Şu an | Hedef |
|---|---|---|---|---|---|---|
| 1 | Secret tarama | Depoya girmiş kimlik bilgisi | Zaten sızmış olanı geri almaz | gitleaks | | |
| 2 | SAST | Kaynak kodda güvenlik deseni (SQL injection, XSS) | Çalışma zamanı davranışı | SonarQube | | |
| 3 | SCA / bağımlılık | Bilinen CVE'li kütüphane | Kendi kodunuzdaki hata | Trivy fs, `npm audit` | | |
| 4 | Container imaj | Temel imajdaki paket açıkları | Uygulama mantığı | Trivy image | | |
| 5 | IaC tarama | Yanlış yapılandırma (açık port, root container) | Uygulama kodu | Trivy config, kubesec | | |
| 6 | DAST | Çalışan uygulamada davranışsal açık | Kaynakta görünen ama tetiklenmeyen | OWASP ZAP | | |

Sonuna iki satır daha ekleyin ve kendiniz doldurun:

| # | Katman | Ne yakalar | Araç |
|---|---|---|---|
| 7 | Runtime güvenlik | Çalışan container'da beklenmeyen davranış | Falco |
| 8 | Policy enforcement | Kurala uymayan nesnenin cluster'a hiç girmemesi | Pod Security Standards, Kyverno, OPA |

**Kilit soru:** Bugün `PAYMENT_API_KEY` kodunuzda gömülü duruyor. Yukarıdaki
katmanlardan hangileri bunu yakalar? Hangileri yakalamaz ve neden?

#### 2. Bir tehdit modeli çıkarın

Ctech Store için STRIDE tablosunu doldurun. Her satırda **somut** olun;
"güvenlik önemlidir" cevabı değil, "şu uç nokta, şu koşulda" cevabı.

| STRIDE | Soru | Ctech Store'da somut örnek | Bugünkü savunma | Eksik olan |
|---|---|---|---|---|
| **S**poofing | Başkası gibi davranabilir mi? | | | |
| **T**ampering | Veri yolda değiştirilebilir mi? | | | |
| **R**epudiation | "Ben yapmadım" denebilir mi? | | | |
| **I**nformation disclosure | Görmemesi gereken veriyi görebilir mi? | | | |
| **D**enial of service | Servisi durdurabilir mi? | | | |
| **E**levation of privilege | Yetkisini yükseltebilir mi? | | | |

Başlangıç için ipuçları — bunları kendi cümlelerinizle genişletin:

- **S**: API'de kimlik doğrulama yok; `/api/orders` çağrısını kim yaptı bilinmiyor.
- **T**: Ingress'te TLS yok; küme dışı trafik düz HTTP.
- **R**: Loglarda correlation ID var ama kullanıcı kimliği yok.
- **I**: `products.js` içindeki SQL injection ile `orders` tablosu okunabilir.
- **D**: Rate limiting yok; `/api/debug/burn` açık kalırsa CPU tüketilir.
- **E**: `ctech-dagitici` hesabı dar tutuldu, ama `default` ServiceAccount token'ı hâlâ pod'lara bağlanıyor.

#### 3. OWASP Top 10 ile eşleştirin

Uygulamanızda **bildiğiniz** açıkları OWASP kategorileriyle eşleştirin:

| OWASP kategorisi | Ctech Store'da karşılığı | Hangi katman yakalar |
|---|---|---|
| A01 Broken Access Control | | |
| A02 Cryptographic Failures | | |
| A03 Injection | `products.js` `/api/products/search` | SAST (Modül 4) |
| A05 Security Misconfiguration | `ENABLE_DEBUG_ENDPOINTS` | IaC tarama |
| A06 Vulnerable Components | `lodash 4.17.20` | SCA |
| A07 Identification/Auth Failures | | |

Boş bırakılan satırlar kasıtlıdır; uygulamanızı okuyup doldurun. Bulamadığınız
kategoriler için "bu uygulamada yok, çünkü..." yazın — o da bir bulgudur.

#### 4. Bulgu yönetimi politikasını yazın

Aynı dosyanın sonuna ekleyin. Bu, Modül 4'te taramaları açtığınızda
"pipeline kırmızı, ne yapacağız" tartışmasının önceden verilmiş cevabıdır.

Doldurmanız gerekenler:

| Şiddet | Pipeline davranışı | Düzeltme süresi | Kim karar verir |
|---|---|---|---|
| CRITICAL | | | |
| HIGH | | | |
| MEDIUM | | | |
| LOW | | | |

Ve kabul (istisna) kuralları:

```markdown
## Bulguyu kabul etme kuralları

Bir bulgu ancak şu üçü birden yazılıysa istisnaya alınır:
1. Gerekçe: neden sömürülebilir değil ya da neden risk kabul edilebilir
2. Sahip: kim sorumlu
3. Son tarih: ne zaman tekrar bakılacak

Gerekçesiz istisna yoktur. "Şimdilik geçelim" bir gerekçe değildir.
```

**Tartışma:** Ekibinizde bir CRITICAL bulgu var, düzeltmesi üç gün sürecek
ve yarın üretime çıkacak bir müşteri taahhüdü var. Kapıyı kapatır mısınız,
istisna mı yazarsınız, taahhüdü mü ertelersiniz? Kararınızı ve gerekçesini
yazın. Tek doğru cevap yok; kararın **kayıtlı** olması esas.

#### 5. Kontrolleri sıraya koyun

Modül 4'te bu kontrolleri pipeline'a ekleyeceksiniz. Sırayı **siz** belirleyin:

```markdown
## Pipeline'daki sıra ve gerekçe

1. ...   çünkü ...
2. ...   çünkü ...
```

İki kural yardımcı olur:

- **En ucuz ve en kesin olan önce.** Secret taraması saniyeler sürer ve
  bulduğunda kesinlikle sorun vardır.
- **Güvenlik build'den önce gelir.** Zaten reddedilecek bir imajı üretmek
  için üç dakika harcamayın.

#### 6. Commit edin

```bash
cd ~/ctech-store
git add GUVENLIK-HARITASI.md
git commit -m "docs(guvenlik): katman haritasi, tehdit modeli ve bulgu politikasi"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-09/dogrula.sh 3
```

Şunlara cevap verebilmelisiniz:

1. Secret tarama ile SAST hangi bulgu sınıflarında örtüşür, hangilerinde ayrışır?
2. Imaj taraması `lodash` CVE'sini yakalar mı? Neden?
3. DAST'ın SAST'ın yakalayamadığı bir açığı somut olarak söyleyin.
4. Gerekçesiz istisna neden yasak?
5. Güvenlik kontrollerini build'den sonraya koysaydınız ne kaybederdiniz?

### Takılırsanız

Tabloları doldururken takılıyorsanız uygulamanın kendisine bakın:

```bash
grep -rn "PAYMENT_API_KEY" api/src/ | head -3
grep -n "query(" api/src/routes/products.js | head -5
grep -n "lodash" api/package.json
kubectl -n ctech get configmap ctech-api-ayar -o yaml | grep DEBUG
```

Dördü de somut bulgudur ve dördü farklı katmana düşer.

### Bitirdiyseniz

Bir sonraki labda bu haritayı pipeline'a çevireceksiniz.

Erken bitirdiyseniz: `GUVENLIK-HARITASI.md` sonuna bir "ilk 90 gün" planı
yazın — sekiz katmanı hangi sırayla ve hangi haftada devreye alırdınız?
Gün 5'te yazdığınız `KALITE-PLANI.md` içindeki kademeli benimseme yaklaşımı
burada da işe yarar.
