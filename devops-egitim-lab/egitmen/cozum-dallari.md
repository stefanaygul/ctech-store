# Çözüm dalları ve günlük çıktı tablosu

Her günün sonunda depoda ne bulunması gerektiği, hangi başlangıç betiğinin
hangi dalı ürettiği.

## Günlük çıktı tablosu

| Gün | Depoya eklenen | Doğrulama |
|---|---|---|
| 1 | Depo kurulumu, `SURUM-NOTLARI.md`, `araclar/surum-onerisi.sh`, `v1.0.0`/`v2.0.0` etiketleri | `lablar/gun-01/dogrula.sh` |
| 2 | `api/Dockerfile`, `api/.dockerignore`, çalışma kâğıdı | `lablar/gun-02/dogrula.sh` |
| 3 | Multi-stage `api/Dockerfile`, `docker-compose.yml`, `.trivyignore` başlangıcı | `lablar/gun-03/dogrula.sh` |
| 4 | `PIPELINE-PLANI.md`, `.gitlab-ci.yml` (kur, test, build, yayınla) | `lablar/gun-04/dogrula.sh` |
| 5 | `.gitlab-ci.yml` (+ kalite, paketle), `KALITE-PLANI.md` | `lablar/gun-05/dogrula.sh` |
| 6 | `ansible/` (role, playbook, Vault, iki envanter), `.gitignore`, deploy job'ı | `lablar/gun-06/dogrula.sh` |
| 7 | `k8s/` (namespace, postgres, redis, api, web, nodeport, ingress, headless), `WORKLOAD-NOTU.md`, `TESHIS-NOTU.md` | `lablar/gun-07/dogrula.sh` |
| 8 | `k8s/` (configmap, secret, probe, limitrange, pvc, hpa, rbac, netpol), `helm/`, `kustomize/`, `araclar/yuk-uret.sh` | `lablar/gun-08/dogrula.sh` |
| 9 | `k8s/90-mavi-yesil.yaml`, `k8s/MIGRATION-NOTU.md`, `GUVENLIK-HARITASI.md`, güvenlik job'ları, düzeltilmiş `products.js` ve `config.js`, ayrı konfigürasyon deposu | `lablar/gun-09/dogrula.sh` |
| 10 | `loglama/`, `izleme/`, `k8s/85-netpol-izleme.yaml`, `OBSERVABILITY-NOTU.md`, `OLAY-CTECH-3391.md`, `POSTMORTEM-CTECH-3391.md` | `lablar/gun-10/dogrula.sh` |

## Dal yapısı

Yakalama betiği `cozum/gun-NN` adında bir dal açar ve o günün sonundaki
tam durumu oraya yazar:

```bash
KATILIMCI=katilimci07 ~/lab/lablar/gun-08/gun-08-baslangic.sh
```

Bu komut:

1. Depoyu Gün 7 sonundaki hale getirir (1-7 arası çözümlerin üst üste binmiş hali)
2. `cozum/gun-07` dalına geçer
3. `KATILIMCI` yer tutucularını gerçek kullanıcı adıyla değiştirir
4. Gün 7'den sonraki günlerde `ansible/.vault-pass` dosyasını geri koyar
   (bu dosya bilerek `.gitignore` içindedir, çözüm dallarında taşınmaz)

## İki depo

Gün 9'dan itibaren **iki depo** vardır:

| Depo | İçerik | Kim yazar |
|---|---|---|
| `<katilimci>-ctech-store` | Uygulama kaynağı, pipeline, manifestler | Uygulama ekibi |
| `<katilimci>-ctech-config` | Argo CD'nin izlediği üretim konfigürasyonu | Pipeline + platform ekibi |

İkinci depoyu katılımcı Gün 9 Modül 2'de kendisi açar. Yakalama betiği
onu üretmez; eksikse eğitmen `lablar/gun-09/cozum/konfig-repo/` içeriğini
verir.

## Çözüm klasörlerinin kuralı

`cozum/` klasörleri **lab adımı değildir**. Yalnızca iki durumda kullanılır:

1. Yetişemeyen katılımcının gün başında yakalaması
2. Eğitmenin doğru sonucu kontrol etmesi

Lab metinlerinde "çözümden kopyalayın" adımı yoktur ve olmamalıdır.
Katılımcı dosyayı kendisi yazar; lab metni gerekli alanları tabloyla,
iskeleti ve ipucuyla verir.

## Kasıtlı bırakılmış tuzaklar

Çözüm klasörleri bu tuzakların **düzeltilmiş** halini içerir, ama yalnızca
tuzağın keşfedildiği günden sonra:

| Tuzak | Hangi güne kadar duruyor |
|---|---|
| `PAYMENT_API_KEY` kodda gömülü | Gün 9 sonuna kadar |
| `lodash 4.17.20` | Gün 9 sonuna kadar |
| `products/search` SQL injection | Gün 9 sonuna kadar |
| Veri tabanı `emptyDir` üzerinde | Gün 8 sonuna kadar |

Yani `lablar/gun-09/cozum/api/src/config.js` temizdir ama
`lablar/gun-08/cozum/` altında hâlâ gömülü anahtar vardır. Bu bilerek
böyledir: Gün 8'de yakalayan katılımcı Gün 9'da o bulguyu kendisi bulmalıdır.
