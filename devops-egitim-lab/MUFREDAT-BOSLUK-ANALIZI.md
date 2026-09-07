# Müfredat boşluk analizi — kapanış kaydı

Bu belge, ilk teslimin müfredatla uyuşmayan yanlarının kaydı ve nasıl
kapatıldığıdır. Yeniden yapılan işin gerekçesi burada durur.

## Ne olmuştu

İlk teslim `ANTIGRAVITY-PROMPT.md` içindeki 35 maddelik lab envanterinden
üretildi. `DevOps-Egitim-Programi-10-Gun.pdf` (40 modül, 10 gün × 4) o
sırada elimizde değildi.

İkisi aynı eğitimi anlatıyor ama yapıları farklı: prompt bir lab listesi,
PDF ise modül bazlı bir müfredat. Sonuç, doğru konuları içeren ama yanlış
sınırlarla bölünmüş bir lab paketiydi.

Üç somut belirti:

1. **Altı modülün lab karşılığı yoktu.** En belirgini Gün 7 Modül 1
   (Kubernetes mimarisi): yalnızca bir kurulum betiği vardı, çalışma
   mantığını gösteren hiçbir şey yoktu.
2. **Yirmi beş modülün lab'ı kısmiydi.** Konu vardı, müfredatın istediği
   alt başlıklar eksikti.
3. **Yirmi bir adım "çözümden kopyala" diyordu.** Katılımcı dosya yazmıyor,
   hazır dosyayı yerine koyuyordu.

## Sayısal durum

| Durum | Önce | Sonra |
|---|---|---|
| Lab karşılığı olmayan modül | 6 | 0 |
| Kısmi karşılanan modül | 25 | 0 |
| Tam karşılanan modül | 9 | 40 |
| "Çözümden kopyala" adımı | 21 | 0 |
| Lab dosyası | 35 (gün bazlı tek dosya) | 40 (modül bazlı) |
| Eğitmen demosu | 0 | 7 |
| Doğrulama kontrolü | 187 | 332 |

## Eklenen konular

Müfredatta olup ilk teslimde bulunmayan başlıklar, eklendikleri yerle:

| Konu | Nereye eklendi |
|---|---|
| Configuration drift, Terraform/Ansible ayrımı | Gun 6 Modul 1 + demo |
| `block`/`rescue`/`always`, değişken önceliği | Gun 6 Modul 2, M4 |
| Ansible Vault | Gun 6 Modul 3 |
| Kademeli dağıtım (`serial`), `max_fail_percentage` | Gun 6 Modul 3 |
| Duman testi ve otomatik geri alma | Gun 6 Modul 4 |
| Control plane bileşenleri, uzlaştırma döngüsü | Gun 7 Modul 1 + demo |
| API nesne anatomisi (`spec` / `status`) | Gun 7 Modul 1 |
| Init container, sidecar | Gun 7 Modul 2 |
| StatefulSet / DaemonSet / Job / CronJob ayrımı | Gun 7 Modul 2 |
| Headless Service, TLS sonlandırma | Gun 7 Modul 3 |
| ConfigMap'in dosya olarak mount edilmesi | Gun 8 Modul 1 |
| `preStop` ve düzgün kapanış | Gun 8 Modul 1 |
| QoS sınıfları | Gun 8 Modul 2 |
| LimitRange / ResourceQuota | Gun 8 Modul 2 |
| `nodeSelector`, affinity, taint/toleration | Gun 8 Modul 2 |
| Kustomize karşılaştırması | Gun 8 Modul 4 |
| Blue/green, canary, feature flag | Gun 9 Modul 1 |
| Geriye uyumlu migration | Gun 9 Modul 1 |
| Push vs pull CD güvenlik farkı | Gun 9 Modul 2 |
| GitOps'ta sır yönetimi | Gun 9 Modul 2 |
| STRIDE, OWASP Top 10, bulgu politikası | Gun 9 Modul 3 (yeni modül) |
| IaC tarama, SBOM, DAST | Gun 9 Modul 4 |
| Trace (üçüncü ayak), log platformu karşılaştırması | Gun 10 Modul 1 |
| Kişisel veri maskeleme, retention | Gun 10 Modul 1 |
| Log tabanlı metrik | Gun 10 Modul 1, M3 |
| USE metodu, Four Golden Signals, exporter'lar | Gun 10 Modul 3 |
| SLI / SLO / error budget | Gun 10 Modul 4 |
| Alert fatigue, page/ticket/dashboard ayrımı | Gun 10 Modul 4 |
| Postmortem kültürü (blameless) | Gun 10 Modul 4 |
| Chaos engineering / game day | Gun 10 Modul 4 |

## Yapısal değişiklikler

**1. Lab dosyası artık modüle karşılık gelir.**
Eskiden gün başına tek bir `LAB.md` (1000+ satır) vardı; şimdi modül
başına bir dosya. Eğitmen anlatımı bitirince ilgili dosyayı açtırır.

**2. Kavram bölümleri kısaldı.**
Anlatım ve slaytlar eğitmende olduğu için lab'daki "Modülden hatırlayın"
bölümü ders değil, **köprü**dür: labı yapabilmek için gereken 3-5 madde.

**3. Kopyalama adımları kaldırıldı.**
Katılımcı artık dosyayı kendisi yazıyor. Lab metni gerekli alanları bir
tabloda veriyor, iskelet gösteriyor, ipucu veriyor — ama tam dosyayı
vermiyor. `cozum/` yalnızca gün başı yakalama mekanizmasıdır.

**4. Her modüle bir "mekanizmayı gör" adımı eklendi.**
Yedi eğitmen demosu ve lab içindeki kanıtlama adımları. Aracın ne yaptığını
göstermeden aracı kullandırmıyoruz.

**5. Doğrulama betikleri modül indeksli ve daha sert.**
`dogrula.sh 3` yalnızca Modül 3'ü kontrol eder. Kontroller dosyada metin
aramaktan çok **çalıştırmaya** dayanıyor: pod silinip geri geldiği
bekleniyor, veri yazılıp pod silindikten sonra okunuyor, ağ politikası
gerçek bir pod'la sınanıyor.

## Kasıtlı bırakılan tuzaklar

Bunlar hata değildir; keşfedilmek üzere bırakılmıştır. Eğitmen erken
söylememelidir.

| Tuzak | Nerede keşfedilir |
|---|---|
| `PAYMENT_API_KEY` kodda gömülü | Gun 9 Modul 4 — secret tarama bulur |
| `lodash 4.17.20` CVE'si | Gun 9 Modul 4 — bağımlılık tarama bulur |
| `products/search` SQL injection | G5'te SonarQube bildirir, Gun 9 Modul 4'te düzeltilir |
| Veri tabanı Deployment'ta, veri geçici | Gun 8 Modul 2 — PVC ile düzeltilir |
| `--check` modunda ön kontrolün sessizce atlaması | Gun 6 Modul 2, M4 |
| NetworkPolicy'nin yük üreticiyi kesmesi | Gun 8 Modul 3 adım 7 |
| NetworkPolicy'nin Prometheus'u kesmesi | Gun 10 Modul 3 adım 4 |
| `patch svc` ile selector'ın birleşmesi (merge vs JSON patch) | Gun 9 Modul 1 adım 7 |
| Helm chart'ının RBAC/NetworkPolicy'yi kapsamaması | Gun 8 Modul 4 adım 8 |

Son üçü özellikle değerlidir: hiçbiri log üretmez, hiçbiri hata mesajı
vermez. Sessiz arızayı teşhis etmeyi öğretirler.
