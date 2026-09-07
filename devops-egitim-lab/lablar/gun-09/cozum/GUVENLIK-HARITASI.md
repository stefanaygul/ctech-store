# Güvenlik katman haritası

Gün 9 Modül 3 labının çıktısı. Modül 4'te kurulan kontrollerin gerekçesi.

## Katmanlar

| # | Katman | Ne yakalar | Ne yakalamaz | Araç | Şu an | Hedef |
|---|---|---|---|---|---|---|
| 1 | Secret tarama | Depoya girmiş kimlik bilgisi | Zaten sızmış olanı geri almaz | gitleaks | var | var |
| 2 | SAST | Kaynak kodda güvenlik deseni | Çalışma zamanı davranışı | SonarQube | var | var |
| 3 | SCA / bağımlılık | Bilinen CVE'li kütüphane | Kendi kodunuzdaki hata | Trivy fs | var | var |
| 4 | Container imaj | Temel imaj paket açıkları | Uygulama mantığı | Trivy image | var | var |
| 5 | IaC tarama | Yanlış yapılandırma | Uygulama kodu | Trivy config | var | var |
| 6 | DAST | Çalışan uygulamada davranışsal açık | Tetiklenmeyen kod yolları | ZAP baseline | rapor | blokla |
| 7 | Runtime güvenlik | Çalışan container'da beklenmeyen davranış | Dağıtım öncesi hiçbir şey | Falco | yok | 90 gün |
| 8 | Policy enforcement | Kurala uymayan nesnenin cluster'a girmesi | Uygulama içi mantık | Pod Security Standards, Kyverno | yok | 90 gün |

### `PAYMENT_API_KEY` örneği

Kodda gömülü bir ödeme anahtarını **1 (secret tarama)** yakalar.
**2 (SAST)** bazı kurallarla yakalayabilir ama güvenilir değildir.
**3, 4, 5, 6** yakalamaz — çünkü hiçbiri kaynak kod metnindeki sabit
değerlere bakmaz. Bu, katmanların birbirinin yerini tutmadığının en
net örneğidir.

## Tehdit modeli (STRIDE)

| STRIDE | Ctech Store'da somut örnek | Bugünkü savunma | Eksik olan |
|---|---|---|---|
| **S**poofing | `/api/orders` çağrısını kimin yaptığı bilinmiyor | Yok | Kimlik doğrulama (OIDC / JWT) |
| **T**ampering | Ingress'te TLS yok, küme dışı trafik düz HTTP | Yok | Ingress TLS + cert-manager |
| **R**epudiation | Loglarda correlation ID var, kullanıcı kimliği yok | Kısmi | Denetim logu, kullanıcı kimliği |
| **I**nformation disclosure | `products/search` SQL injection ile diğer tablolar okunabilir | SAST bulguyu görüyor | Parametreli sorgu (Modül 4'te düzeltildi) |
| **D**enial of service | Rate limiting yok; `/api/debug/burn` CPU tüketir | Kaynak limitleri, HPA | Rate limit, debug uçlarının kapalı olması |
| **E**levation of privilege | `default` ServiceAccount token'ı pod'lara bağlanıyor | RBAC dar tutuldu | `automountServiceAccountToken: false` |

## OWASP eşlemesi

| Kategori | Ctech Store'da karşılığı | Hangi katman yakalar |
|---|---|---|
| A01 Broken Access Control | `/api/orders` yetki kontrolü yok | DAST, manuel gözden geçirme |
| A02 Cryptographic Failures | TLS yok, Secret base64 | IaC tarama, mimari gözden geçirme |
| A03 Injection | `products.js` arama sorgusu | SAST |
| A05 Security Misconfiguration | `ENABLE_DEBUG_ENDPOINTS`, root container | IaC tarama |
| A06 Vulnerable Components | `lodash 4.17.20` | SCA |
| A07 Identification/Auth Failures | Kimlik doğrulama katmanı hiç yok | Mimari gözden geçirme |

Son satır önemlidir: **hiçbir tarama aracı "bu uygulamada kimlik doğrulama
yok" demez.** Var olmayan bir şeyin eksikliğini araç bulamaz; tehdit
modelleme bulur.

## Bulgu yönetimi politikası

| Şiddet | Pipeline davranışı | Düzeltme süresi | Kim karar verir |
|---|---|---|---|
| CRITICAL | Kırar, merge engellenir | 24 saat | Takım lideri + güvenlik |
| HIGH | Kırar, merge engellenir | 7 gün | Takım lideri |
| MEDIUM | Raporlar, kırmaz | Sprint içi | Geliştirici |
| LOW | Raporlar | Backlog | Geliştirici |

## Bulguyu kabul etme kuralları

Bir bulgu ancak şu üçü birden yazılıysa istisnaya alınır:

1. **Gerekçe** — neden sömürülebilir değil ya da neden risk kabul edilebilir
2. **Sahip** — kim sorumlu
3. **Son tarih** — ne zaman tekrar bakılacak

Gerekçesiz istisna yoktur. "Şimdilik geçelim" bir gerekçe değildir.

Kapıyı tamamen kapatmak istisna değildir; kapıyı kapatan ekip bir daha açmaz.
Tek bir bulguyu gerekçeli istisnaya almak, kapıyı kapatmaktan her zaman iyidir.

## Pipeline'daki sıra ve gerekçe

1. **`guvenlik:sir-taramasi`** — saniyeler sürer ve bulduğunda kesinlikle sorun vardır
2. **`guvenlik:bagimlilik`** — hızlı, build gerektirmez
3. **`guvenlik:iac`** — hızlı, build gerektirmez
4. **`kalite:sonarqube`** — daha yavaş, test sonuçlarına ihtiyaç duyar
5. **`build`** — üç dakika; yalnızca yukarıdakiler geçtiyse
6. **`imaj-taramasi`** — imaj olmadan çalışamaz
7. **`guvenlik:dast`** — çalışan uygulama gerektirir, en pahalısı

Kural: **en ucuz ve en kesin olan önce; güvenlik build'den önce.**
Zaten reddedilecek bir imajı üretmek için üç dakika harcamayın.
