# Üretim ortamı konfigürasyonu

Bu dizini Argo CD izler. Buraya atılan her commit üretime yansır.

## Sırların yönetimi — verilen karar

Şu an `values.yaml` içindeki `api.gizli` bloğu **düz metin** duruyor ve bu
kabul edilemez. GitOps'un doğal sonucudur: her şey git'te olacaksa sırlar da
git'te olacak.

Değerlendirilen üç seçenek:

| Yaklaşım | Nasıl çalışır | Bedeli |
|---|---|---|
| **Sealed Secrets** | Cluster'daki controller'ın public key'iyle şifrelenir; git'e şifreli hali girer, yalnızca o cluster açabilir | Cluster'a bağımlı; anahtar kaybolursa sırlar açılamaz, felaket kurtarma planı gerekir |
| **External Secrets Operator** | Git'e yalnızca *referans* girer; gerçek değer Vault / AWS Secrets Manager'dan çekilir | Ek altyapı ve onun da işletilmesi |
| **SOPS + age/KMS** | Dosya şifreli commit edilir, çözme anahtarı ayrı yönetilir | Anahtar dağıtımı elle; geliştirici makinelerine anahtar dağıtmak gerekir |

**Karar: External Secrets Operator.**

Gerekçe: Kurumda zaten bir secret yöneticisi var ve rotasyon oradan
yapılıyor. Sealed Secrets seçseydik rotasyon her seferinde yeni bir commit
gerektirirdi ve sır değişimi kod değişikliği gibi görünürdü. SOPS ise
anahtar dağıtımı sorununu geliştirici makinelerine taşıyordu.

Geçiş tamamlanana kadarki ara çözüm: `ctech-api-gizli` Secret'ı cluster'da
elle oluşturulur, chart onu **üretmez** (`api.gizliUret: false`) ve Argo CD
`prune` etmemesi için şu annotation ile işaretlenir:

```yaml
metadata:
  annotations:
    argocd.argoproj.io/sync-options: Prune=false
```

İş kalemi: CTECH-402. Son tarih: 2026-11-15.

## Bu dizine kim yazar

| Değişiklik | Kim yapar | Nasıl |
|---|---|---|
| İmaj etiketi | Uygulama pipeline'ı (`gitops:etiket-guncelle`) | Otomatik commit |
| Replica sayısı, kaynak limitleri | Platform ekibi | Merge request |
| Yeni ortam değişkeni | Uygulama ekibi | Merge request, platform onayı |
| Sırlar | Hiç kimse | External Secrets üzerinden, bu depoya girmez |

`main` dalı korumalıdır; doğrudan push kapalıdır. Pipeline'ın attığı commit
de bir merge request üzerinden geçer.
