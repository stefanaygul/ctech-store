# Lab haritası — 40 modül, 40 lab

Bu paket `DevOps-Egitim-Programi-10-Gun.pdf` müfredatının **lab
katmanıdır**. Anlatım ve slaytlar eğitmendedir; burada yalnızca
katılımcının elleriyle yaptığı iş vardır.

Her gün 4 modül, her modülün bir labı. Toplam **40 lab**.

## Süre mantığı

Gün 6 saat. Kabaca:

```
6 saat = 360 dk
  - 45 dk  ara + öğle
  - 25 dk  açılış, kapanış, doğrulama
  ------
  290 dk  modül başına ~72 dk
           bunun ~40 dk'sı lab, ~32 dk'sı anlatım
```

Lab süreleri 25-45 dk arasında değişir. Toplam lab süresi günde 150-165 dk;
kalanı anlatıma ve tartışmaya kalır.

## Günler

### Gün 1 — DevOps Kültürü, Git ve Sürüm Yönetimi
Gün sonu çıktısı: Uzak depoda, etiketlenmiş, sürümlenmiş bir kod tabanı.

| Modül | Lab | Süre |
|---|---|---|
| 1 · DevOps kültürü ve değer akışı | [Değer akışı haritası](lablar/gun-01/LAB-1-deger-akisi.md) | 40 dk |
| 2 · Git ile işbirliği | [Dal, çakışma, merge request](lablar/gun-01/LAB-2-branch-conflict-mr.md) | 40 dk |
| 3 · Sürüm yönetimi | [SemVer, Conventional Commits, changelog](lablar/gun-01/LAB-3-versiyonlama.md) | 35 dk |
| 4 · Geliştirme ortamı | [Bağımlılıklar ve registry erişimi](lablar/gun-01/LAB-4-gelistirme-ortami.md) | 30 dk |

### Gün 2 — Container Teknolojileri
Gün sonu çıktısı: Uygulamayı çalıştıran, best practice'lere uygun bir imaj.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Container nedir, sanallaştırmadan farkı | [Elle mini container](lablar/gun-02/LAB-1-mini-container.md) | 40 dk |
| 2 · Docker mimarisi ve CLI | [Yaşam döngüsü, katman, hacim, ağ](lablar/gun-02/LAB-2-docker-cli.md) | 40 dk |
| 3 · Dockerfile yazımı | [İlk imaj ve PID 1 sinyal testi](lablar/gun-02/LAB-3-dockerfile.md) | 40 dk |
| 4 · Best practice | [Katman, önbellek, güvenlik](lablar/gun-02/LAB-4-best-practice.md) | 35 dk |

### Gün 3 — İmaj Optimizasyonu, Compose ve Registry
Gün sonu çıktısı: Optimize, taranmış ve registry'de etiketlenmiş imajlar.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Multi-stage build | [İmaj küçültme ve katman arkeolojisi](lablar/gun-03/LAB-1-multi-stage.md) | 40 dk |
| 2 · Docker Compose | [Dört servisli yerel ortam](lablar/gun-03/LAB-2-compose.md) | 40 dk |
| 3 · Registry ve etiketleme | [Üç etiket stratejisi, digest, retention](lablar/gun-03/LAB-3-registry-stratejisi.md) | 35 dk |
| 4 · İmaj güvenliği | [Tarama ve sertleştirme](lablar/gun-03/LAB-4-image-guvenligi.md) | 40 dk |

### Gün 4 — CI/CD ve GitLab Pipeline
Gün sonu çıktısı: Her push'ta çalışan, imaj üretip registry'ye iten pipeline.

| Modül | Lab | Süre |
|---|---|---|
| 1 · CI/CD kavramları | [Elle ölçüm ve pipeline planı](lablar/gun-04/LAB-1-elle-olcum-ve-plan.md) | 30 dk |
| 2 · Runner ve ilk pipeline | [Runner kaydı, ilk job](lablar/gun-04/LAB-2-runner-ilk-pipeline.md) | 40 dk |
| 3 · Tam pipeline | [Aşamalar, cache, artifact, kurallar](lablar/gun-04/LAB-3-tam-pipeline.md) | 45 dk |
| 4 · Sorun giderme | [Dört bozuk pipeline vakası](lablar/gun-04/LAB-4-bozuk-pipeline.md) | 40 dk |

### Gün 5 — Test Entegrasyonu, SonarQube ve Quality Gate
Gün sonu çıktısı: Kalite kapısından geçmeyen kodun registry'ye çıkamadığı pipeline.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Test stratejisi ve pipeline entegrasyonu | [Testler ve coverage](lablar/gun-05/LAB-1-test-entegrasyonu.md) | 35 dk |
| 2 · SonarQube kurulumu | [Kurulum ve yapılandırma sorunları](lablar/gun-05/LAB-2-sonarqube.md) | 40 dk |
| 3 · Quality Gate | [Kapıyı bağla, kır, düzelt](lablar/gun-05/LAB-3-quality-gate.md) | 40 dk |
| 4 · Kalite yönetişimi ve artifact akışı | [Package registry ve build promotion](lablar/gun-05/LAB-4-artifact-akisi.md) | 35 dk |

### Gün 6 — Infrastructure as Code ve Ansible
Gün sonu çıktısı: Ön kontrol yapan, duman testi çalıştıran ve başarısızlıkta otomatik geri alan dağıtım.

| Modül | Lab | Süre |
|---|---|---|
| 1 · IaC kavramı ve Ansible temelleri | [Envanter ve ad-hoc komutlar](lablar/gun-06/LAB-1-envanter-adhoc.md) | 30 dk |
| 2 · Playbook yazımı | [Playbook ve idempotency kanıtı](lablar/gun-06/LAB-2-playbook-idempotency.md) | 40 dk |
| 3 · Role, Vault ve dağıtım | [Role, Vault, kademeli dağıtım](lablar/gun-06/LAB-3-role-vault.md) | 45 dk |
| 4 · Pipeline entegrasyonu ve ön kontrol | [Ön kontrol, duman testi, geri alma](lablar/gun-06/LAB-4-pipeline-onkontrol.md) | 40 dk |

### Gün 7 — Kubernetes Temelleri
Gün sonu çıktısı: Cluster üzerinde çalışan ve dışarıdan erişilebilen uygulama.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Mimari ve çalışma mantığı | [Cluster ve uzlaştırma döngüsü](lablar/gun-07/LAB-1-cluster-ve-uzlastirma.md) | 35 dk |
| 2 · Temel workload nesneleri | [Deployment, init container, self-healing](lablar/gun-07/LAB-2-workload-nesneleri.md) | 40 dk |
| 3 · Service discovery ve networking | [Service, Ingress, headless](lablar/gun-07/LAB-3-service-ingress.md) | 40 dk |
| 4 · Sorun giderme pratiği | [Beş bozuk manifest](lablar/gun-07/LAB-4-sorun-giderme.md) | 45 dk |

### Gün 8 — Üretime Hazır Kubernetes ve Helm
Gün sonu çıktısı: Helm ile paketlenmiş, limitli, sağlık kontrollü, kalıcı veriye sahip uygulama.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Konfigürasyon, secret ve sağlık kontrolü | [ConfigMap, Secret, probe](lablar/gun-08/LAB-1-konfigurasyon-ve-probe.md) | 40 dk |
| 2 · Kaynak yönetimi ve storage | [Kaynak, QoS, PVC, HPA](lablar/gun-08/LAB-2-kaynak-ve-depolama.md) | 45 dk |
| 3 · Yetkilendirme ve izolasyon | [RBAC ve NetworkPolicy](lablar/gun-08/LAB-3-rbac-ve-ag-izolasyonu.md) | 30 dk |
| 4 · Helm ile paketleme | [Chart yazımı ve iki ortam](lablar/gun-08/LAB-4-helm-paketleme.md) | 40 dk |

### Gün 9 — Continuous Delivery, GitOps ve DevSecOps
Gün sonu çıktısı: Güvenlik kontrolleri gömülü, GitOps ile yönetilen teslimat hattı.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Deployment stratejileri | [Rolling, rollback, blue/green, canary](lablar/gun-09/LAB-1-deployment-stratejileri.md) | 45 dk |
| 2 · GitOps | [Argo CD, konfigürasyon reposu, drift](lablar/gun-09/LAB-2-gitops.md) | 45 dk |
| 3 · DevSecOps kavramlar | [Katman haritası ve bulgu politikası](lablar/gun-09/LAB-3-devsecops-katmanlari.md) | 25 dk |
| 4 · Güvenlik kontrolleri | [Secret, bağımlılık, imaj, IaC, DAST](lablar/gun-09/LAB-4-guvenlik-kontrolleri.md) | 45 dk |

### Gün 10 — Logging, Monitoring ve Alerting
Gün sonu çıktısı: Logları toplanan, metrikleri izlenen, anomalide uyarı üreten sistem.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Observability ve logging | [Log toplama ve sorgulama](lablar/gun-10/LAB-1-log-toplama.md) | 40 dk |
| 2 · Log ile sorun giderme | [Olay senaryosu CTECH-3391](lablar/gun-10/LAB-2-olay-senaryosu.md) | 45 dk |
| 3 · Metrikler ve Prometheus | [Metrik toplama ve RED](lablar/gun-10/LAB-3-prometheus.md) | 40 dk |
| 4 · Dashboard, alerting ve kapanış | [Dashboard, alarm, SLO, postmortem](lablar/gun-10/LAB-4-dashboard-ve-alarm.md) | 40 dk |

## Günler birbirine nasıl bağlanır

Her günün çıktısı ertesi günün girdisidir:

```
G1 etiketli depo
 └─ G2 imaj
     └─ G3 registry'de optimize imaj
         └─ G4 imajı üreten pipeline
             └─ G5 kalite kapısı + yayın paketi
                 └─ G6 sunucuya otomatik dağıtım
                     └─ G7 cluster'da çalışan uygulama
                         └─ G8 Helm ile paketlenmiş, üretime hazır
                             └─ G9 GitOps + güvenlik taramaları
                                 └─ G10 gözlemlenebilir sistem
```

Yetişemeyen katılımcı `lablar/gun-baslangic.sh --gun N` ile o günün
başlangıç durumuna atlar; zinciri kırmaz.

## Eğitmen demoları

Mekanizmayı göstermeden aracı kullandırmıyoruz. Yedi çalıştırılabilir demo:

| Demo | Ne gösterir |
|---|---|
| `gun-02/demo/01-mini-container.sh` | Container'ın namespace + cgroup + chroot olduğunu |
| `gun-02/demo/02-katmanli-dosya-sistemi.sh` | overlayfs'in whiteout dosyalarını |
| `gun-02/demo/03-cgroup-kaynak-siniri.sh` | Bellek limitinin çekirdek tarafından uygulandığını |
| `gun-02/demo/04-pid1-sinyal.sh` | exec form ile shell form arasındaki sinyal farkını |
| `gun-03/demo/01-katman-arkeolojisi.sh` | Silinen sırrın imaj katmanında durduğunu |
| `gun-06/demo/01-yapilandirma-kaymasi.sh` | İki özdeş sunucunun nasıl ayrıştığını |
| `gun-07/demo/01-uzlastirma-dongusu.sh` | Silinen pod'u kimin geri getirdiğini |

## Doğrulama

Her günün `dogrula.sh` betiği modül numarasıyla çalışır:

```bash
~/lab/lablar/gun-07/dogrula.sh      # gunun tamami
~/lab/lablar/gun-07/dogrula.sh 3    # sadece Modul 3
```

| Gün | Kontrol sayısı |
|---|---|
| 1 | 26 |
| 2 | 26 |
| 3 | 30 |
| 4 | 24 |
| 5 | 24 |
| 6 | 42 |
| 7 | 34 |
| 8 | 42 |
| 9 | 41 |
| 10 | 44 |
| **Toplam** | **333** |

Betikler **çalıştırarak** doğrular: pod siler ve geri geldiğini bekler,
veri yazar ve pod'u silip tekrar okur, ağ politikasını gerçek bir pod'la
sınar, `--check` modunun sessizce atlamadığını sayar.

## Kurallar

1. Katılımcı dosya **yazar**, çözümden kopyalamaz.
2. Her komut kopyala-yapıştır çalışır; beklenen çıktı verilir.
3. `cozum/` klasörü yalnızca gün başı yakalama içindir, lab adımı değildir.
4. Doğrulama betiği katılımcının kendi ürettiğini kontrol eder, çalıştırarak.
5. Her modülde en az bir "mekanizmayı gör" adımı vardır.
