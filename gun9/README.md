# Gun 9 - Continuous Delivery, GitOps ve Guvenlik (kind + GitLab + Argo CD + Kyverno)

| Dosya | Ne icin |
|---|---|
| `04-kavramlar.md` | Kisa kavram notlari |
| `ogrenciye/komutlar.md` | Derste kullanilan komutlarin ozeti |
| `ogrenciye/genis-uygulama-yonergesi.md` | Uctan uca uygulama yonergesi (pipeline -> GitOps -> politika) |
| `ogrenciye/evde-uygulama.md` | Evde tekrar icin alistirma |
| `k8s-demo/` | Uygulama reposunun kaynagi — `ci-adimlar/` pipeline'in adim adim halleri |
| `gitops-config/` | Dagitim reposunun kaynagi (Argo CD Application'lar, ortamlar, chart) |
| `guvenlik/` | RBAC (dar yetkili SA), Kyverno politikalari, root pod, imzasiz pod ornekleri |
| `kurulum/` | Argo CD / Kyverno manifestleri, kind registry betigi, ci-deploy RBAC, kubeconfig betigi, cosign acik anahtari |
| `sahte-anahtar/` | Demo 8 icin SAHTE AWS anahtari (secret tarama alistirmasi) |

Calisma sirasi: `k8s-demo/ci-adimlar/adim-0` -> `adim-N` pipeline'i adim adim buyutur;
`gitops-config/uygulamalar/` Argo CD'ye verilir; `guvenlik/` dosyalari sirayla uygulanir.
