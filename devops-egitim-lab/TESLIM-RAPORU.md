# Teslim raporu

Bu belge lab paketinin ne icerdigini, neyin **gercekten calistirilarak**
dogrulandigini ve neyin dogrulanamadigini listeler.

## Özet

Bu paket, `DevOps-Egitim-Programi-10-Gun.pdf` müfredatının **40 modülünün
her birine bir lab** sağlar. Anlatım ve slaytlar eğitmendedir; buradaki
metinler ders anlatmaz, katılımcının elleriyle yapacağı işi tarif eder.

| | Sayı |
|---|---|
| Lab (modül başına bir tane) | 40 |
| Eğitmen demosu (çalıştırılabilir) | 7 |
| Doğrulama kontrolü | 333 |
| Bozuk senaryo vakası | 11 |
| Kasıtlı bırakılmış tuzak | 11 |

**Yeniden yapım notu:** İlk teslim `ANTIGRAVITY-PROMPT.md` içindeki 35
maddelik lab envanterinden üretilmişti; müfredat PDF'i o sırada elimizde
yoktu. İkisi aynı eğitimi anlatıyor ama farklı sınırlarla bölüyor. Paket
müfredata göre yeniden yapıldı. Ayrıntısı:
[`MUFREDAT-BOSLUK-ANALIZI.md`](MUFREDAT-BOSLUK-ANALIZI.md)

## Doğrulama ortamı

Bu raporda "doğrulandı" demek, **o işin gerçekten çalıştırıldığı** anlamına
gelir. Çalıştırılamayan işler ayrı bir listede.

| Bileşen | Nerede doğrulandı |
|---|---|
| Uygulama, Docker, Compose, imaj tarama | macOS (arm64) + Docker Desktop |
| Ansible role, Vault, `serial`, geri alma | systemd çalıştıran iki Ubuntu 24.04 container |
| Kubernetes (manifest, probe, PVC, HPA, RBAC, NetworkPolicy, Helm) | kind v1.34, üç düğüm, kindnet + metrics-server |
| Argo CD Application şeması | Argo CD `stable`, canlı CRD'ye `--dry-run=server` |
| Loki, Promtail, Prometheus, Grafana, Alertmanager | Aynı kind cluster'ı |
| Güvenlik taramaları | Trivy 0.58+, gitleaks (container imajı) |

Eğitim ortamı k3s kullanır; kind yalnızca doğrulama içindir. Manifestler
ikisinde de aynı davranır, tek fark Ingress controller'ıdır (k3s Traefik,
kind ingress-nginx) ve lab metni k3s'i esas alır.

## Modül durumları

Her satır bir modülün labıdır. "Doğrulandı" sütunu, o labın teknik
içeriğinin gerçekten çalıştırıldığını gösterir.

### Gün 1 — Git ve sürüm yönetimi

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Değer akışı | Belge alıştırması | Teknik doğrulama yok; çıktı `DEGER-AKISI.md` |
| 2 · Git işbirliği | Evet | Dal, çakışma, merge, `--no-merges` commit sayımı |
| 3 · Sürüm yönetimi | Evet | `surum-onerisi.sh` gerçek commit geçmişinden `2.0.0` önerdi |
| 4 · Geliştirme ortamı | Evet | `npm ci` vs `npm install`, lock dosyası, EBADENGINE (`.npmrc`) |

### Gün 2 — Container temelleri

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Container nedir | Evet | Dört demo çalıştırıldı: namespace, overlayfs, cgroup, PID 1 |
| 2 · Docker CLI | Evet | Yaşam döngüsü, katman, hacim, ağ |
| 3 · Dockerfile | Evet | **Gerçek sinyal testi**: `docker stop` süresi ve çıkış kodu ölçüldü |
| 4 · Best practice | Evet | Katman sırası, önbellek isabeti, non-root çalıştırma |

### Gün 3 — İmaj optimizasyonu ve registry

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Multi-stage | Evet | Katman arkeolojisi demosu: silinen sır imaj tarball'ında okundu |
| 2 · Compose | Evet | Dört servis ayağa kalktı, uçtan uca istek geçti |
| 3 · Registry stratejisi | Evet | Üç etiket, digest sorgusu (OCI medya tipleriyle), retention davranışı |
| 4 · İmaj güvenliği | Evet | Trivy taraması, `apk upgrade` ile düzeltme |

### Gün 4 — CI/CD

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Kavramlar ve plan | Kısmen | `PIPELINE-PLANI.md` yapısı doğrulandı; süre ölçümü katılımcıya ait |
| 2 · Runner ve ilk pipeline | Hayır | GitLab sunucusu gerekir |
| 3 · Tam pipeline | Kısmen | YAML şeması ve iş mantığı doğrulandı, çalıştırılamadı |
| 4 · Bozuk pipeline | Evet | Dört vakanın YAML hatası tekrar üretildi |

### Gün 5 — Test ve kalite kapısı

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Test entegrasyonu | Evet | Testler çalıştı, coverage ölçüldü (~%39) |
| 2 · SonarQube | Hayır | SonarQube sunucusu gerekir |
| 3 · Quality gate | Hayır | Aynı |
| 4 · Artifact akışı | Kısmen | Tekrarlanabilir tar doğrulandı; package registry yüklemesi GitLab ister |

### Gün 6 — Ansible

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Envanter ve ad-hoc | Evet | İki systemd container'ına SSH, `ping`, `setup`, drift demosu |
| 2 · Playbook ve idempotency | Evet | İki çalıştırma, ikincisi `changed=0`; `--check` modu ve `check_mode: false` |
| 3 · Role, Vault, serial | Evet | Vault şifreleme/çözme, `serial: 1` ile sıralı dağıtım |
| 4 · Ön kontrol ve geri alma | **Evet** | Bozuk sürüm dağıtıldı: app1 geri alındı, app2'ye hiç geçilmedi |

Gün 6'nın en önemli kanıtı sonuncusudur: `rescued=1`, `current -> r3`,
ikinci sunucu recap'te hiç görünmüyor.

### Gün 7 — Kubernetes temelleri

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Mimari ve uzlaştırma | Evet | Pod silindi, geri geldi; ReplicaSet elle küçültüldü, controller geri çekti |
| 2 · Workload nesneleri | Evet | Init container, Job, self-healing, DNS çözümleme |
| 3 · Service ve networking | Evet | NodePort 200, Ingress host bazlı 200/404, headless DNS çok IP döndü |
| 4 · Bozuk manifest | Evet | Beş vaka uygulanıp teşhis edildi |

### Gün 8 — Üretime hazır Kubernetes ve Helm

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Konfigürasyon ve probe | Evet | ConfigMap dosya mount'u pod restart olmadan güncellendi (restart=0); env güncellenmedi |
| 2 · Kaynak ve storage | Evet | Üç QoS sınıfı üretildi; **OOMKilled exit 137** gözlendi; LimitRange varsayılan verdi, `max` aşımı reddedildi; PVC ile veri pod silindikten sonra durdu; **HPA %953 CPU'da 2→6 ölçekledi** |
| 3 · RBAC ve NetworkPolicy | Evet | `auth can-i` matrisi; yetkisiz pod redis'e **erişemedi**, `app: api` etiketli pod erişti |
| 4 · Helm | Evet | Chart lint, render, iki ayrı namespace'e iki release, Kustomize overlay |

### Gün 9 — CD, GitOps, DevSecOps

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Deployment stratejileri | Evet | Blue/green geçişi ve **anlık geri alma**; canary %87/%13 trafik bölünmesi ölçüldü |
| 2 · GitOps | Kısmen | Argo CD kuruldu, Application şeması canlı CRD'ye doğrulandı; senkron gerçek git sunucusu ister |
| 3 · DevSecOps kavramlar | Belge alıştırması | Çıktı `GUVENLIK-HARITASI.md` |
| 4 · Güvenlik kontrolleri | Evet | gitleaks planted key'i buldu; Trivy `fs`/`image`/`config` çalıştı; **SQL injection sömürüldü** (`count: 6`), SBOM üretildi (CycloneDX 1.6, 321 bileşen) |

### Gün 10 — Observability

| Modül | Doğrulandı | Nasıl |
|---|---|---|
| 1 · Log toplama | Evet | Loki'ye stream aktı, log tabanlı metrik (204 satır/5 dk), `correlation_id` label **değil** |
| 2 · Olay senaryosu | Evet | Arıza enjekte edildi, %16 hata oranı ölçüldü, `error: "timeout"` yanıltması doğrulandı |
| 3 · Prometheus | Evet | Hedefler NetworkPolicy yüzünden DOWN kaldı, yol açılınca UP oldu; RED üçlüsü sorgulandı |
| 4 · Dashboard ve alarm | Evet | Alarm `inactive → pending → firing` geçişi ve webhook'a `firing`/`resolved` bildirimi |

## Doğrulanamayan işlerin listesi

Bu maddeler GitLab CE ya da gerçek bir git sunucusu gerektirdiği için bu
ortamda çalıştırılamadı. Materyal üretildi; YAML geçerliliği ve job yapısı
programatik olarak doğrulandı, kullanılan tüm container imaj etiketlerinin
varlığı teyit edildi.

| # | Ne | Nerede | Nasıl doğrulanmalı |
|---|---|---|---|
| 1 | GitLab CE + registry + SonarQube kurulumu | `ortam/kurulum-ortak.sh` | Eğitmen sunucusunda bir kez çalıştırın |
| 2 | Runner kaydı ve ilk pipeline | G4 M2 | Runner kaydedip örnek pipeline'ı itin |
| 3 | Uçtan uca CI pipeline çalıştırması | G4 M3 | `main` dalına bir commit itin |
| 4 | Bozuk pipeline vakalarının GitLab üzerinde üretilmesi | G4 M4 | Dört vakayı sırayla itip logları karşılaştırın |
| 5 | SonarQube analizi ve quality gate | G5 M2-M3 | Analizi çalıştırıp kapıyı kırın |
| 6 | Package registry'ye yayın paketi yükleme | G5 M4 | `paketle:yayin` job'ını çalıştırın |
| 7 | Pipeline'dan Ansible ile dağıtım | G6 M4 | `deploy:sunucu` job'ını elle tetikleyin |
| 8 | k3s kurulum betiği | G7 M1 | Bir Ubuntu makinesinde çalıştırın |
| 9 | Özel registry'den k3s ile imaj çekme | G7 M1 | `registries.yaml` sonrası bir pod çalıştırın |
| 10 | Argo CD'nin GitLab deposundan senkron etmesi | G9 M2 | Repo secret'ı ile Application oluşturun |
| 11 | GitOps job'unun konfigürasyon deposuna commit atması | G9 M2 | `main` dalına bir commit itin |
| 12 | DAST (ZAP baseline) taraması | G9 M4 | Çalışan uygulamaya karşı bir kez çalıştırın |

**Öneri:** Eğitimden bir gün önce bu on iki maddeyi bir katılımcı
makinesinde baştan sona bir kez çalıştırın. Yaklaşık 3-4 saat sürer ve
eğitim günündeki sürprizlerin tamamını önceden görürsünüz.

### Doğrulama ortamı ile eğitim ortamı arasındaki farklar

Doğrulama kind üzerinde yapıldı, eğitim k3s kullanacak. Bilinen farklar:

| Konu | kind (doğrulama) | k3s (eğitim) | Etkisi |
|---|---|---|---|
| Ingress controller | ingress-nginx | Traefik | `ingressClassName` değeri farklı; lab metni Traefik yazıyor |
| metrics-server | Elle kuruldu | Hazır gelir | Yok |
| StorageClass | `standard` (local-path) | `local-path` | Yok |
| NetworkPolicy | kindnet uyguluyor | k3s'in kendi controller'ı uyguluyor | Yok; ikisi de uyguluyor |
| Ansible hedefleri | Docker container (systemd) | Aynı | Yok |

Bir de test ortamı kaynaklı iki nokta doğrulanamadı (gerçek ortamda sorun
değildir):

- `50-web-nodeport.yaml` dry-run'da "port already allocated" verdi; aynı
  portu kullanan bir servis zaten çalışıyordu. Gerçek apply çalıştı.
- `bozuk-manifest/vaka-3` dry-run'da namespace bulunamadı hatası verdi;
  `--dry-run=server` namespace'i gerçekten oluşturmadığı için. Gerçek apply çalıştı.

---

## Egitimden once egitmenin yapmasi gerekenler

### Bir hafta once

1. Makineleri temin edin: 1 egitmen sunucusu + 12 katilimci makinesi
   (`ortam/00-on-kosullar.md` icindeki tabloya gore)
2. Ag ve port erisimini dogrulatin (80, 5050, 9000 egitmen sunucusunda)
3. Katilimci makinelerinde sudo yetkisi oldugunu teyit edin

### Uc gun once

4. `sudo ./ortam/kurulum-ortak.sh --katilimci-sayisi 12` calistirin
   (GitLab ilk acilisi 10-15 dakika surer)
5. `ortam/.olusan-sifreler.txt` dosyasini guvenli bir yere alin
6. GitLab'da 12 kullanici, 24 depo ve SonarQube quality gate'inin
   olustugunu dogrulayin

### Bir gun once

7. Her katilimci makinesinde `sudo ./ortam/kurulum-katilimci.sh ...` calistirin
8. Her makinede `./ortam/dogrula-ortam.sh --rol katilimci` cikis kodu 0 versin
9. `ortam/on-cekme-listesi.txt` icindeki tum imajlarin cekildigini dogrulayin
   (dogrulama betigi bunu kontrol eder)
10. **Yukaridaki "dogrulanamayan islerin listesi"ni bir makinede bastan sona
    calistirin** (yaklasik 3 saat)
11. Bozuk senaryolari bir kez kendiniz cozun (sureleri olcun, ipuclarini tazeleyin)

### Egitim sabahi

12. GitLab ve SonarQube'un ayakta oldugunu kontrol edin
13. Katilimcilara kullanici adi ve sifrelerini dagitin
14. Projeksiyon ve terminal yazi tipini en az 16 puntoya ayarlayin
15. `egitmen/sik-takilinan-noktalar.md` dosyasini ikinci ekranda acik tutun

---

## Kaynak hesabi

### Katilimci makinesi (12 adet)

| Kaynak | Minimum | Onerilen | Neden |
|---|---|---|---|
| vCPU | 2 | **4** | Gun 3 imaj build, Gun 7 cluster, Gun 8 HPA yuk testi |
| RAM | 8 GB | **8 GB** | Asagidaki dagilima bakin |
| Disk | 60 GB | **80 GB** | Imajlar, k3s, Docker katmanlari, Loki/Prometheus verisi |

Gun 10'da (en yuklu gun) bellek dagilimi:

| Bilesen | Bellek |
|---|---|
| Isletim sistemi | ~800 MB |
| Docker daemon + Ansible hedefleri (app1, app2, db, cache) | ~600 MB |
| k3s control plane + sistem pod'lari | ~900 MB |
| Uygulama (api x2, web, postgres, redis) | ~500 MB |
| Prometheus + Grafana + Alertmanager + alarm alicisi | ~900 MB |
| Loki + Promtail | ~700 MB |
| **Toplam** | **~4,4 GB** |
| Bos pay (build, tarayici, editor) | ~3,6 GB |

Argo CD (Gun 9) ~800 MB daha ister. Gun 9 ve Gun 10 yiginlarinin
**ayni anda** calismasi 8 GB'ta sikisir. Cozum: Gun 10 sabahi

```bash
kubectl -n argocd scale deploy --all --replicas=0
```

Bu, `lablar/gun-10/LAB.md` icinde de yazili.

Disk dagilimi:

| Ne | Alan |
|---|---|
| Container imajlari (on cekme listesi dahil) | ~14 GB |
| k3s ve containerd | ~8 GB |
| Docker build cache | ~10 GB |
| Loki + Prometheus verisi (kisitli) | ~3 GB |
| Isletim sistemi ve araclar | ~12 GB |
| **Toplam** | **~47 GB** |
| Guvenli pay | 80 GB onerilir |

### Egitmen sunucusu (1 adet)

| Kaynak | Deger | Neden |
|---|---|---|
| vCPU | 8 | GitLab (Puma + Sidekiq) ve SonarQube (Elasticsearch) |
| RAM | 24 GB | GitLab ~8 GB, SonarQube ~4 GB, Postgres ~2 GB, pay |
| Disk | 250 GB | 12 katilimci x 10 gun boyunca itilen imajlar ve artifact'lar |

Registry disk kullanimi: katilimci basina gunde ~3 imaj x ~220 MB
x 10 gun x 12 katilimci = yaklasik **80 GB**. Artifact'lar ve GitLab
verisiyle birlikte 250 GB rahat eder.

### Toplam

| | CPU | RAM | Disk |
|---|---|---|---|
| 12 katilimci makinesi | 48 vCPU | 96 GB | 960 GB |
| 1 egitmen sunucusu | 8 vCPU | 24 GB | 250 GB |
| **Genel toplam** | **56 vCPU** | **120 GB** | **1,2 TB** |

---

## Riskli gordugum noktalar

Etkisi ve olasiligina gore siralandi.

### 1. Gün 4 Modül 2 — Runner kaydı (en yüksek risk)

**Neden riskli:** Dort parametre birden dogru olmali (URL, token, ag modu,
docker soketi). Biri yanlissa belirti pipeline'in "pending" beklemesidir ve
bu belirti kok nedeni gostermez. Ustelik `--docker-network-mode ctech-lab`
parametresi eksikse sorun **Gun 6'da** ortaya cikar; iki gun sonra.

**Tampon:** 20 dakika.

**Onlem:** Kayit komutunu tam haliyle bir metin dosyasina yazip dagitin.
Katilimcilar elle yazmasin. Kayit sonrasi hemen
`sudo gitlab-runner verify` calistirtin.

### 2. Gün 9 Modül 2 — Argo CD ve bellek

**Neden riskli:** Iki sorun birden. Argo CD deposuna erisim icin secret'in
`argocd.argoproj.io/secret-type=repository` etiketi tasimasi gerekir;
bu unutulunca hata mesaji "authentication required" olur ve kimlik
bilgisi aranir. Ayrica 8 GB makinede Argo CD + uygulama + (varsa) izleme
sikisir; pod'lar `Pending` kalir.

**Tampon:** 20 dakika.

**Onlem:** Secret olusturma komutunu iki satir halinde dagitin (create + label).
Argo CD kurulumundan once `kubectl -n ctech scale deploy --all --replicas=1`.

### 3. Gün 5 Modül 2 — SonarQube projectKey uyuşmazlığı

**Neden riskli:** Katilimci SonarQube'da projeyi elle olusturur;
key'i pipeline'daki `$CI_PROJECT_PATH_SLUG` degeriyle ayni yazmazsa
analiz "Project not found" der. Sinifin yarisi bunu yapar.

**Tampon:** 15 dakika.

**Onlem:** Pipeline'in ilk calistirmasinda `echo $CI_PROJECT_PATH_SLUG`
satiri ekletin ve ciktiyi SonarQube'a yazdirtin. Ya da projeyi
`kurulum-ortak.sh` icinde onceden olusturun (betik su an olusturmuyor;
kasitli, cunku katilimcinin SonarQube arayuzunu gormesi isteniyor).

### 4. Gün 7 Modül 1-2 — Registry'den imaj çekme

**Neden riskli:** k3s Docker'in `insecure-registries` ayarini kullanmaz;
kendi `registries.yaml` dosyasina ihtiyaci vardir. Kurulum betigi bunu
yazar ama `/etc/hosts` satiri eksikse ya da betik k3s kurulumundan **sonra**
calistirilmissa ayar okunmaz.

**Tampon:** 15 dakika.

**Onlem:** Gun 7 Modul 1 adim 6'daki registry testini atlamayin. Sorun
oradayken bulunursa 2 dakikada cozulur; Modul 2'de bulunursa 15 dakika
kaybettirir.

### 5. Gün 8 Modül 4 — NodePort çatışması

**Neden riskli:** Helm chart'i ayni NodePort'u (30080) kullanir.
Gun 7'nin duz manifestleri silinmezse "port is already allocated" hatasi alinir.
Hata mesaji acik ama katilimci Helm'i sucladigi icin yanlis yerde arar.

**Tampon:** 10 dakika.

**Onlem:** Gun 8 Modul 4 adim 8 ("eski manifestleri kaldirin") lab metninde
kalin harflerle yazili. Sozel olarak da vurgulayin.

### 6. Gün 10 — İzleme yığını ve bellek

**Neden riskli:** Prometheus, Grafana, Alertmanager, Loki ve Promtail
birlikte ~1,6 GB ister. Argo CD hala calisiyorsa toplam 8 GB'i zorlar.
Belirti: pod'lar `Pending` ya da rastgele `OOMKilled`.

**Tampon:** 20 dakika.

**Onlem:** Gun 10 sabahi Argo CD'yi olceklendirerek kapatin.
Kaynak limitleri zaten kisitli ayarlandi; daha da dusurmek Prometheus'u
calismaz hale getirir.

### 7. İlk gün imaj çekme süresi

**Neden riskli:** On cekme yapilmadiysa Gun 2 Modul 3'te `node:20.11-bullseye`
(yaklasik 1 GB) 12 makineye ayni anda inmeye calisir. Ag doyar, lab 20 dakika
sarkar.

**Tampon:** 20 dakika (on cekme yapilmadiysa).

**Onlem:** `dogrula-ortam.sh` on cekme listesini kontrol eder ve eksik
imaj sayisini bildirir. Bu kontrolun `PASS` verdigini egitimden **once** gorun.

### 8. Gün 6 — SSH anahtarı ve iki envanter

**Neden riskli:** CI job'i icinde kullanilan envanter, yerelde kullanilandan
farklidir (container adi vs 127.0.0.1:2201). Katilimci bunu kavramadan
`inventory.ini` ile CI job'ini calistirmaya kalkarsa `UNREACHABLE` alir.

**Tampon:** 15 dakika.

**Onlem:** Gun 6 Modul 4 adim 6'da iki envanterin **neden** farkli oldugunu
tahtada cizin. "Ayni sunucular, farkli aglardan farkli adreslerle gorunur."

---

### 9. Gün 10 Modül 3 — NetworkPolicy'nin Prometheus'u kesmesi

**Belirti:** Prometheus hedefleri `down`, `context deadline exceeded`.
Uygulama sağlıklı, log temiz, hiçbir yerde sebep yazmıyor.

**Sebep:** Gün 8 Modül 3'te namespace varsayılan olarak kapatıldı;
Prometheus `izleme` namespace'inde ve ona yol açılmadı.

**Bu bilerek bırakılmıştır** ve Gün 10 Modül 3 adım 4'ün konusudur. Katılımcı kendisi
keşfetmeli. Ama 10 dakikadan uzun sürerse müdahale edin; ders "ağ
politikası sessizce keser" dersidir, "bul bakalım" oyunu değil.

**Süre:** 10-15 dk (tampon içinde).

### 10. Gün 9 Modül 1 — Blue/green label çakışması

**Belirti:** Canary trafik oranı beklenenden farklı çıkıyor.

**Sebep:** Mavi/yeşil Deployment'larına `app: api` label'ı verilirse,
Gün 8'de Helm ile kurulan pod'lar da aynı Service'e düşer.

**Önlem:** Lab metni `app: api-surum` kullanılmasını söylüyor ve neden
olduğunu açıklıyor. Katılımcı kopyalarken atlarsa `get endpoints` sayısını
pod sayısıyla karşılaştırtın.

**Süre:** 5-10 dk.

### 11. İki depo (Gün 9'dan itibaren)

**Sorun:** Gün 9 Modül 2'de katılımcı ikinci bir GitLab projesi
(`<kullanıcı>-ctech-config`) açar. Bunu unutan ya da yetkisi olmayan
katılımcı GitOps labını yapamaz.

**Önlem:** Eğitmen sunucusu kurulumunda 12 katılımcının **ikişer** projesini
önceden açtırın. `ortam/kurulum-ortak.sh` bunu yapıyorsa doğrulayın; yapmıyorsa
Gün 9 sabahı 10 dakika ayırın.

**Süre:** Önceden yapılırsa 0; yapılmazsa 15-20 dk.

## Bilincli tasarim tercihleri

Bunlar eksiklik degil, tercih. Sorulursa aciklamak icin.

| Tercih | Neden |
|---|---|
| Node.js, Java degil | k3s + izleme yigini + build ayni 8 GB makinede; JVM sigmaz |
| Registry TLS'siz | Sertifika yonetimi egitimin konusu degil; `00-on-kosullar.md` icinde uyarildi |
| Runner'a docker soketi | Kaniko/Buildah kurulumu bir gun daha ister; Gun 9'da risk tartisiliyor |
| Ansible hedefleri container | Katilimci basina iki ek VM maliyeti; systemd'li container ayni davranisi verir |
| Gun 7'de emptyDir, Gun 8'de PVC | Veri kaybini once yasatmak, sonra cozdurmek |
| Gun 2'de tek asamali Dockerfile | Boyut sorununu once gorup sonra cozmek |
| Kalite kapisi yeni kod uzerinde | "Once tum borcu odeyelim" yaklasimi hicbir zaman baslamaz |
| Olay senaryosu izlemeden once | Logla bulmayi ogrenip sonra metrikle hizlandirmak |
| `.trivyignore` sifir bulguya zorlamiyor | Sifir bulgu gercekci degil; gerekcelendirilmis kabul gercekci |
