# CTech Bootcamp - Docker, CI/CD, Ansible, Kubernetes, GitOps ve Gozlemlenebilirlik Lablari

Bu depo bootcamp boyunca yaptigimiz lablarin, ornek kodlarin ve atolye senaryolarinin
ogrenci kopyasidir. Her gunun klasorunde `ogrenciye/` altinda komut ozetleri ve ornekler,
`cozumler/` altinda atolye cozumleri bulunur. **Cozumlere bakmadan once senaryoyu kendiniz deneyin.**

| Klasor | Konu | Nereden baslamali |
|---|---|---|
| `docker-lab3/` | Multi-stage build, BuildKit (cache/secret mount, multi-arch) | `README.md` |
| `docker-lab4/` | Compose: healthcheck, profiles, override, secrets | `README.md` |
| `docker-lab5/` | Image etiketleme disiplini, promotion | `README.md` |
| `gun4/` | GitLab CI temelleri: pipeline, services, rules, sablon, environment | `ogrenciye/ornek-*.yml`, atolye: `ci-demo-bozuk/` |
| `gun5/` | Kalite kapilari: test coverage, SonarQube, Semgrep, Jenkins karsilastirmasi | `ogrenciye/`, atolye: `ci-demo-atolye/` |
| `gun6/` | Ansible: envanter, idempotency, role, kademeli deploy, pipeline; Terraform ile EC2/Docker | `04-kavramlar.md`, `ogrenciye/`, atolye: `ansible-atolye/` |
| `gun7/` | Kubernetes temelleri (kind): Deployment, Service, ConfigMap, Probe, YAML tuzaklari | `04-kavramlar.md`, `ogrenciye/komutlar.md`, atolye: `k8s-atolye/` |
| `gun8/` | Helm chart, rolling update, kaynak limitleri, hata ayiklama | `04-kavramlar.md`, `ogrenciye/komutlar.md`, atolye: `k8s-atolye/` |
| `gun9/` | Continuous Delivery, GitOps (Argo CD), RBAC, Kyverno, imza/secret tarama | `gun9/README.md` |
| `gun10/` | Gozlemlenebilirlik: Istio, Prometheus, Loki, Grafana, Jaeger, uyari kurallari | `gun10/README.md` |

## Ortam

Lablar su araclarla calistirildi: Docker Desktop, `kind` (Kubernetes 1.34), `kubectl`, `helm`,
GitLab CE + gitlab-runner (Docker container olarak, `gitlab.local` adiyla), Argo CD 3.2, Kyverno 1.19,
Istio 1.31, Ansible, Terraform.

- **GitLab**: derste kullandigimiz `http://gitlab.local:8929` adresi kendi kurulumunuza gore degisir.
  Pipeline ornekleri `gitlab.local:5050` registry'sine push eder; kendi adresinizle degistirin.
- **kind**: `gun7/k8s-demo/kind-config.yaml` ile cluster acabilirsiniz. Gun 9 icin containerd'nin HTTP registry
  ayari `gun9/kurulum/kind-registry-ayarla.sh` ile yapilir.
- **Istio**: `gun10/kurulum/` betikleri `gun10/kurulum/istio-1.31.0/` dizinini bekler; Istio 1.31.0'i
  indirip oraya acin (`curl -L https://istio.io/downloadIstio | ISTIO_VERSION=1.31.0 sh -`).
- **Gun 6 (AWS)**: Terraform ornekleri kendi AWS hesabinizi ve SSH anahtarinizi ister;
  `gun6/terraform-demo/terraform.tfvars.example` dosyasini kopyalayip doldurun. Bulut erisimi yoksa
  `gun6/inventory/yedek-docker.yml` ile yerel Docker container'larina karsi calisabilirsiniz.
- **Gun 9/10 repolari**: `gun9/k8s-demo/` ve `gun9/gitops-config/` GitLab'a iki ayri proje olarak
  yuklenmisti. Kendi GitLab'inizda bu iki projeyi yaratip klonlarini `calisma/` altina koyun;
  `gun10/kurulum/01-repo-hazirla.sh` Gun 10 icerigini bu klonlara uygular.

## Dikkat

- `gun9/sahte-anahtar/aws.env` **gercek bir anahtar degildir**; Gun 9 secret tarama demosu icin uydurma degerdir.
- `gun9/kurulum/cosign.pub` demo imzalarini dogrulayan acik anahtardir; ozel anahtar pakete dahil degildir,
  imza demosu icin kendi cift anahtarinizi uretin (`cosign generate-key-pair`).
