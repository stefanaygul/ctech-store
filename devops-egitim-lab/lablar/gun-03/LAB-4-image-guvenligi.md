# Gün 3 · Modül 4 — Image güvenliği ve mimari değerlendirme
## Lab: Tarama, raporlama, base image değişimi sonrası karşılaştırma

**Süre:** 35 dk · **Ön koşul:** Lab 1

### Modülden hatırlayın

- CVE severity bir **öncelik** göstergesidir, bir emir değil. CRITICAL bir
  bulgu kullanılmayan bir kod yolundaysa, HIGH bir bulgu ana akıştaysa
  ikincisi daha aciledir.
- **Fixable** bulgu bir `FixedVersion` taşır; **non-fixable** taşımaz.
  İkisi farklı şekilde yönetilir.
- Bulguların çoğu temel imajdan gelir. Tek bir `FROM` satırı değişikliği
  yüzlerce bulguyu kapatabilir.
- Katman arkeolojisi: `RUN rm` silmez, gizler. Sır imaj arşivinde kalır.

### Ne yapacaksınız

Dünkü ve bugünkü imajları tarayıp **bulgu sayılarını kaydedeceksiniz**.
Sonra kalanları azaltacak ve azaltılamayanları ayırt edeceksiniz.

Amaç sıfıra inmek değil; sayıyı bilmek ve neyin düzeltilebilir olduğunu
söyleyebilmek.

> **Uyarı:** Bulgu sayıları tarama gününe göre değişir. Aşağıdaki sayılar
> referanstır. **Kendi sayılarınızı kaydedin.**

### Başlamadan önce

```bash
trivy --version
docker images ctech-api --format '{{.Tag}}\t{{.Size}}'
```

`ctech-api:v2` (bullseye) ve `ctech-api:v3` (alpine) imajlarının ikisi de
duruyor olmalı.

### Adımlar

#### 1. Veri tabanını hazırlayın (2 dk)

```bash
trivy image --download-db-only
```

Eğitmen bunu önceden yaptırdıysa hızlı geçer.

#### 2. Dünkü imajı tarayın: ÖNCE (5 dk)

```bash
trivy image --scanners vuln --severity HIGH,CRITICAL ctech-api:v2 | tail -20
```

Referans ölçüm:

```
ctech-api:v2 (debian 11.9)
Total: 2575 (HIGH: 2333, CRITICAL: 242)

Node.js
Total: 26 (HIGH: 25, CRITICAL: 1)
```

**ÖNCE = 2601.** Ölçüm tablosuna yazın.

Bulgular iki bölümde: işletim sistemi paketleri ve uygulama bağımlılıkları.
İkisi farklı sorumluluk alanıdır.

#### 3. Bugünkü imajı tarayın: SONRA (5 dk)

```bash
trivy image --scanners vuln --severity HIGH,CRITICAL ctech-api:v3 | tail -20
```

Referans ölçüm:

```
ctech-api:v3 (alpine 3.23.4)
Total: 4 (HIGH: 4, CRITICAL: 0)

Node.js
Total: 26 (HIGH: 25, CRITICAL: 1)
```

**SONRA = 30.** Tek satırlık bir değişiklik (temel imaj) işletim sistemi
bulgularını 2575'ten 4'e indirdi.

Node.js bölümü değişmedi: bağımlılıklarınız aynı.

Ölçüm tablosuna yazın ve düşüş oranını hesaplayın.

#### 4. Fixable ve non-fixable ayrımını yapın (5 dk)

```bash
trivy image --scanners vuln --severity HIGH,CRITICAL --format json ctech-api:v3 \
  | python3 -c "
import sys, json
d = json.load(sys.stdin)
duzeltilebilir, duzeltilemez = [], []
for r in d.get('Results', []):
    for v in (r.get('Vulnerabilities') or []):
        (duzeltilebilir if v.get('FixedVersion') else duzeltilemez).append(
            (v['PkgName'], v['InstalledVersion'], v['VulnerabilityID'], v.get('FixedVersion','-')))
print('DUZELTILEBILIR:', len(duzeltilebilir))
for x in sorted(set(duzeltilebilir))[:8]: print('  ', ' '.join(x))
print('DUZELTILEMEZ  :', len(duzeltilemez))
for x in sorted(set(duzeltilemez))[:5]: print('  ', ' '.join(x[:3]))
"
```

Düzeltilebilir bulgular bir `FixedVersion` taşır. Düzeltilemezler için
üretici henüz yama yayınlamamıştır; onlar **etki değerlendirmesi** ile
yönetilir, düzeltmeyle değil.

#### 5. İşletim sistemi bulgularını kapatın (5 dk)

Kalan dört OS bulgusuna bakın:

```bash
trivy image --scanners vuln --severity HIGH,CRITICAL --format json ctech-api:v3 \
  | python3 -c "
import sys, json
d = json.load(sys.stdin)
for r in d.get('Results', []):
    if r.get('Class') != 'os-pkgs': continue
    for v in (r.get('Vulnerabilities') or []):
        print(v['VulnerabilityID'], v['PkgName'], v['InstalledVersion'], '->', v.get('FixedVersion','yok'))
"
```

Referans çıktı:

```
CVE-2026-14456 libcrypto3 3.5.6-r0 -> 3.5.8-r0
CVE-2026-45447 libcrypto3 3.5.6-r0 -> 3.5.7-r0
CVE-2026-14456 libssl3 3.5.6-r0 -> 3.5.8-r0
CVE-2026-45447 libssl3 3.5.6-r0 -> 3.5.7-r0
```

Dördünün de düzeltmesi var; imaj eski. `api/Dockerfile` ikinci aşamasında
`WORKDIR` satırından sonra ekleyin:

```dockerfile
RUN apk --no-cache upgrade
```

Yeniden build edip tarayın:

```bash
docker build -t ctech-api:v3 api
trivy image --scanners vuln --severity HIGH,CRITICAL ctech-api:v3 | tail -12
docker images ctech-api:v3 --format 'boyut: {{.Size}}'
```

Referans ölçüm: OS katmanı **0**, toplam **26**, boyut **227MB**.
Hedef hâlâ tutuyor (300 MB altı).

#### 6. Kalan bulguları sınıflandırın (5 dk)

```bash
trivy image --scanners vuln --severity HIGH,CRITICAL ctech-api:v3 \
  | grep -A30 "Node.js" | head -20
```

Kalan bulguları üç kutuya ayırın ve çalışma kâğıdına yazın:

| Kaynak | Nasıl düzeltilir | Kaç tane |
|---|---|---|
| Kendi bağımlılığınız (`lodash`, `express`) | `package.json` güncellenir | |
| npm'in kendi bağımlılığı (`glob`, `cross-spawn`) | Temel imaj yükseltilir | |
| Düzeltmesi yayınlanmamış | Gerekçe ile kabul edilir | |

Bu ayrımı Gün 9'da pipeline'a kural olarak yazacağız. Bugün sadece görün.

#### 7. Sır taramasını çalıştırın (3 dk)

```bash
trivy image --scanners secret ctech-api:v3 | head -20
```

İmajın içinde bir sır bulundu mu? Nerede?

Eğitmenin demoda gösterdiği katman arkeolojisini kendiniz tekrarlamak
isterseniz:

```bash
~/lab/lablar/gun-03/demo/01-katman-arkeolojisi.sh
```

Bulduğunuz sırrı **bugün düzeltmeyin**; Gün 9 Modül 4'te ele alacağız.

```bash
git add api/Dockerfile
git commit -m "build: isletim sistemi paketleri guncelleniyor"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-03/dogrula.sh
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `trivy` "failed to download vulnerability DB" | İnternet yok ya da hız limiti | `--skip-db-update` ile önceden inen DB'yi kullanın |
| Tarama çok uzun sürüyor | DB ilk kez iniyor | İlk taramada normaldir |
| `ctech-api:v2` bulunamadı | İmaj silinmiş | Referans sayıları kullanın ya da `git stash` ile eski Dockerfile'ı build edin |
| `apk upgrade` sonrası sayı değişmedi | Build önbellekten geldi | `docker build --no-cache -t ctech-api:v3 api` |
| `apk: not found` | İkinci aşama alpine değil | `FROM node:20-alpine` olmalı |
| Sayılarınız referanstan çok farklı | CVE veri tabanı güncellendi | Normaldir; önemli olan ÖNCE/SONRA oranı |

### Bitirdiyseniz

- `trivy image --format json` çıktısını işleyip yalnızca `FixedVersion`
  değeri olan bulguları listeleyin. Düzeltilebilir bulgu oranı nedir?
- `trivy image --exit-code 1 --severity CRITICAL ctech-api:v3` çalıştırıp
  çıkış kodunu okuyun. Bu parametre Gün 9'da pipeline'ı durdurmak için kullanılacak.
- `trivy config api/Dockerfile` çalıştırın. Yapılandırma taraması ne buldu?
- Mikroservis mimarisi tartışması: bu uygulama `api` ve `web` olarak ikiye
  bölünmüş. Üçüncü bir servis (`siparis`) ayırmak isteseydiniz hangi veriyi
  kim sahiplenirdi? Senkron mu asenkron mu iletişim kurardınız? Kararınızı
  güvenlik, performans, kararlılık, maliyet ve operasyonel yük ölçütleriyle
  gerekçelendirin.
