# Gün 8 · Modül 4 — Helm ile paketleme
## Lab: Chart yazımı ve iki ayrı ortama kurulum

**Süre:** 40 dk · **Ön koşul:** Modül 3 labı (tüm manifestler hazır)

### Modülden hatırlayın

- **Sorun:** Aynı uygulamayı dev, test ve prod'a kurmak için manifestleri kopyalayıp sayıları elle değiştirmek. Üç kopya, üç kez unutulan değişiklik.
- **Helm** manifestleri şablona çevirir; değişen kısımlar `values.yaml` içine taşınır.
- **Release** bir chart'ın bir kurulumudur. Aynı chart farklı release adlarıyla defalarca kurulabilir.
- **`helm template`** hiçbir şey kurmadan sonucu basar. Şablon hatası ayıklamanın tek makul yolu budur.
- **Kustomize** alternatiftir: şablon değil, temel manifestlere **yama** uygular.

### Ne yapacaksınız

Manifestlerinizi bir Helm chart'ına dönüştüreceksiniz. Şablonları **siz**
yazacaksınız — hazır dosya kopyalamak yok. Sonra aynı chart'ı iki farklı
ortama farklı değerlerle kuracak, sürüm geçmişi ve geri alma mekanizmasını
göreceksiniz.

### Başlamadan önce

```bash
helm version
kubectl -n ctech get all | head -8
```

### Adımlar

#### 1. Önce sorunu görün

Uygulamanızı ikinci bir ortama kurmanız gerekseydi ne yapardınız?

```bash
ls ~/ctech-store/k8s/*.yaml | wc -l
grep -rn "namespace: ctech" ~/ctech-store/k8s/*.yaml | wc -l
grep -rn "replicas:" ~/ctech-store/k8s/*.yaml
```

Namespace her dosyada sabit, replica sayıları sabit, imaj etiketi sabit.
İkinci ortam için hepsini kopyalayıp elle değiştirmek gerekir. Üçüncü ortamda
biri unutulur.

#### 2. Chart iskeletini oluşturun

```bash
cd ~/ctech-store
mkdir -p helm && cd helm
helm create ctech-store
rm -rf ctech-store/templates/*
rm -f ctech-store/values.yaml
```

`helm create` bir örnek chart üretir; içindekileri silip kendinizinkini
yazacaksınız.

`Chart.yaml` düzenleyin:

```yaml
apiVersion: v2
name: ctech-store
description: Ctech Store - API, web, postgres ve redis
type: application
version: 0.1.0        # chart surumu
appVersion: "1.0.0"   # icindeki uygulamanin surumu
```

İki sürüm farkı önemlidir: chart'ta bir şablon düzeltirseniz `version` artar,
`appVersion` değişmez.

#### 3. Değerleri tanımlayın

`values.yaml` yazın. **Manifestlerinizde ortamdan ortama değişecek her şeyi**
buraya çıkarın:

```yaml
adAlani: ctech

imaj:
  registry: registry.egitim.local:5050
  proje: egitim/KATILIMCI-ctech-store
  cekmePolitikasi: IfNotPresent

api:
  replicaSayisi: 2
  etiket: v1
  kaynaklar:
    requests: {cpu: 50m, memory: 96Mi}
    limits:   {cpu: 500m, memory: 256Mi}
  ayar:
    LOG_LEVEL: info
    CACHE_TTL_SECONDS: "30"
    SLOW_START_SECONDS: "0"
    ENABLE_DEBUG_ENDPOINTS: "false"
  gizli:
    DB_PASSWORD: ctech
  hpa:
    etkin: false
    minReplica: 2
    maxReplica: 6
    hedefCpuYuzde: 60

web:
  replicaSayisi: 1
  etiket: v1
  nodePort: 30080

postgres:
  etkin: true
  imaj: postgres:16-alpine
  depolama: 2Gi

redis:
  etkin: true
  imaj: redis:7-alpine
```

**Karar:** Sırlar `values.yaml` içinde duruyor. Bu bir ödün. Gerçek üretimde
`values.yaml` git'e girer ve sırlar oraya yazılmaz; Sealed Secrets, External
Secrets Operator ya da bulut sağlayıcının secret yöneticisi kullanılır.
Gün 9'da GitOps'ta bu sorun tekrar karşınıza çıkacak.

#### 4. Yardımcı şablonları yazın

`templates/_helpers.tpl` — tekrarlanan parçalar:

```
{{- define "ctech.etiketler" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "ctech.apiImaj" -}}
{{ .Values.imaj.registry }}/{{ .Values.imaj.proje }}/api:{{ .Values.api.etiket }}
{{- end }}
```

`web` için de benzerini yazın.

`{{-` ve `-}}` işaretleri boşluk kırpar. Helm çıktısı YAML olduğu için girinti
kritiktir; şablon hatalarının büyük kısmı buradan çıkar.

#### 5. API şablonunu yazın

`templates/api.yaml`. `k8s/30-api.yaml` dosyanızı açın ve **yanına** yazın;
kopyalamayın, dönüştürün. Değişecek yerler:

| Manifestte | Şablonda |
|---|---|
| `namespace: ctech` | `namespace: {{ .Values.adAlani }}` |
| `name: api` | `name: {{ .Release.Name }}-api` |
| `replicas: 2` | `replicas: {{ .Values.api.replicaSayisi }}` |
| `image: registry.../api:v1` | `image: {{ include "ctech.apiImaj" . }}` |
| `resources: {...}` | `{{- toYaml .Values.api.kaynaklar \| nindent 12 }}` |
| ConfigMap adı `api-ayar` | `{{ .Release.Name }}-api-ayar` |

Aynı dosyaya ConfigMap, Secret ve Service'i de koyun. ConfigMap `data`
bölümünü `values.yaml`'daki haritadan üretin:

```
data:
{{- range $anahtar, $deger := .Values.api.ayar }}
  {{ $anahtar }}: {{ $deger | quote }}
{{- end }}
  DB_HOST: {{ .Release.Name }}-postgres
  DB_PORT: "5432"
```

HPA'yı koşullu yapın:

```
{{- if .Values.api.hpa.etkin }}
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
...
{{- end }}
```

**Neden `{{ .Release.Name }}-api`?** Aynı namespace'e iki release kurulabilsin
diye. Sabit ad yazarsanız ikinci kurulum birincisini ezer.

#### 6. Kalan şablonları yazın

`templates/web.yaml`, `templates/postgres.yaml`, `templates/redis.yaml`.

`postgres` ve `redis` için `{{- if .Values.postgres.etkin }}` sarmalayıcısı
koyun — yönetilen bir veri tabanı kullanan ortamda kapatılabilsin.

`templates/NOTES.txt` yazın; `helm install` sonrası ekrana basılır:

```
{{ .Chart.Name }} {{ .Chart.Version }} kuruldu (release: {{ .Release.Name }}).

Durum:
  kubectl -n {{ .Values.adAlani }} get pods -l app.kubernetes.io/instance={{ .Release.Name }}
```

#### 7. Chart'ı doğrulayın — kurmadan

```bash
cd ~/ctech-store/helm
helm lint ctech-store
helm template test ctech-store | head -40
helm template test ctech-store | kubectl apply --dry-run=client -f - | tail -12
```

Üç aşama, üç farklı hata sınıfı yakalar:

| Komut | Ne yakalar |
|---|---|
| `helm lint` | Chart yapısı, eksik zorunlu alanlar |
| `helm template` | Şablon sözdizimi ve girinti hataları |
| `kubectl apply --dry-run` | Geçersiz Kubernetes nesnesi |

Şablon hatası alırsanız: hata mesajındaki satır numarası **render edilmiş**
çıktıya aittir, şablon dosyanıza değil. `helm template ctech-store --debug`
ile üretilen tam YAML'ı görün.

#### 8. Eski manifestleri kaldırın ve chart'ı kurun

```bash
kubectl delete namespace ctech
kubectl create namespace ctech
cd ~/ctech-store/helm
helm install ctech ctech-store -n ctech
kubectl -n ctech get pods
```

Chart yalnızca **uygulamayı** kapsıyor. RBAC, NetworkPolicy, LimitRange ve
ResourceQuota chart'ın dışında kaldı; namespace'i sildiğinizde onlar da gitti.
Geri koyun:

```bash
cd ~/ctech-store
kubectl apply -f k8s/25-limitrange.yaml -f k8s/70-rbac.yaml -f k8s/80-networkpolicy.yaml
```

**Bu bir tercih.** Bu nesneler çoğu kurumda platform ekibinin sorumluluğundadır;
uygulama chart'ının onları taşıması, uygulamayı kuran herkesin ağ politikası ve
yetki tanımlayabilmesi demektir. Ayrı tutmak yetki sınırını korur.

Karşı argüman da geçerlidir: ayrı tutulan şey unutulur, bugün olduğu gibi.
Ekibinizde kararı verirken sorulacak soru şudur: *bu nesneyi kim değiştirmeli
ve değişiklik hangi gözden geçirmeden geçmeli?*

#### 9. İkinci ortamı kurun

Aynı chart, farklı değerler, farklı namespace:

```bash
helm install ctech-test ctech-store -n ctech-test --create-namespace \
  --set adAlani=ctech-test \
  --set api.replicaSayisi=1 \
  --set api.ayar.LOG_LEVEL=debug \
  --set web.nodePort=30081 \
  --set postgres.etkin=false

helm list -A
kubectl -n ctech-test get pods
```

**Tek chart, iki ortam, sıfır kopyalanmış dosya.** Bu labın bütün amacı budur.

Gerçek kullanımda `--set` yerine ortam dosyası yazılır:

```bash
# values-test.yaml
helm install ctech-test ctech-store -n ctech-test -f values-test.yaml
```

#### 10. Sürüm geçmişi ve geri alma

```bash
helm upgrade ctech ctech-store -n ctech --set api.replicaSayisi=3
helm history ctech -n ctech
kubectl -n ctech get pods -l app.kubernetes.io/instance=ctech | grep -c api
```

Geri alın:

```bash
helm rollback ctech 1 -n ctech
helm history ctech -n ctech
```

Helm her release'in tam halini cluster'da bir Secret olarak saklar:

```bash
kubectl -n ctech get secret -l owner=helm
```

**Çalışma kâğıdına yazın:** Biri `kubectl edit deployment` ile replica sayısını
elle değiştirse, `helm rollback` bunu düzeltir mi? `helm history` bu değişikliği
görür mü?

#### 11. Kustomize ile karşılaştırın

Helm tek seçenek değildir. Kustomize `kubectl` içinde gelir ve **şablon
kullanmaz**; temel manifestlere yama uygular.

```bash
mkdir -p ~/ctech-store/kustomize/{temel,ortamlar/test}
cp ~/ctech-store/k8s/30-api.yaml ~/ctech-store/kustomize/temel/ 2>/dev/null || true
cat > ~/ctech-store/kustomize/temel/kustomization.yaml <<'EOF'
resources:
  - 30-api.yaml
EOF
cat > ~/ctech-store/kustomize/ortamlar/test/kustomization.yaml <<'EOF'
resources:
  - ../../temel
namespace: ctech-test
replicas:
  - name: api
    count: 1
EOF
kubectl kustomize ~/ctech-store/kustomize/ortamlar/test | grep -E "namespace:|replicas:"
```

| | Helm | Kustomize |
|---|---|---|
| Yaklaşım | Şablon + değerler | Temel manifest + yama |
| Manifest okunabilirliği | Şablon, düz YAML değil | Her dosya geçerli YAML |
| Koşullu blok | `{{ if }}` ile kolay | Zor; ayrı overlay gerekir |
| Sürüm geçmişi / rollback | Var | Yok (git'e bırakılır) |
| Paket dağıtımı | Chart repository | Yok |
| Kurulum | Ayrı araç | `kubectl` içinde |

**Karar kriteri:** Başkalarına dağıtacağınız, çok sayıda opsiyonu olan bir
uygulama yazıyorsanız Helm. Kendi uygulamanızı birkaç ortama kuruyorsanız
Kustomize genelde daha az karmaşıktır. İkisini birlikte kullanmak da
mümkündür — Helm ile render edip Kustomize ile yamalamak.

#### 12. Chart'ı paketleyip commit edin

```bash
cd ~/ctech-store/helm
helm package ctech-store
ls *.tgz
cd ~/ctech-store
echo "helm/*.tgz" >> .gitignore
git add helm/ kustomize/ .gitignore
git commit -m "feat(helm): ctech-store chart'i ve kustomize karsilastirmasi"
```

`.tgz` git'e girmez; paket üretilen bir şeydir, kaynağı chart dizinidir.
Gün 9'da pipeline bu paketi üretip yayınlayacak.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-08/dogrula.sh 4
```

Şunlara cevap verebilmelisiniz:

1. `version` ile `appVersion` ne zaman ayrı ayrı artar?
2. Nesne adlarına `{{ .Release.Name }}` öneki koymasaydınız ne olurdu?
3. `helm template` ile `helm install --dry-run` arasındaki fark nedir?
4. `helm rollback` cluster'daki elle yapılmış bir değişikliği düzeltir mi?
5. Sırların `values.yaml` içinde durması neden sorun? Üç alternatif sayın.
6. Hangi durumda Kustomize'ı Helm'e tercih edersiniz?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `error converting YAML to JSON` | Şablon girintisi bozuk; `helm template --debug` ile render'ı okuyun |
| `nil pointer evaluating interface` | `values.yaml` içinde o anahtar yok |
| `cannot re-use a name that is still in use` | Aynı release adı var; `helm list -A` ile bakın |
| İkinci kurulum birinciyi ezdi | Nesne adlarına `{{ .Release.Name }}` koymadınız |
| `toYaml` çıktısı yanlış girintili | `nindent` değeri yanlış; hedef girintinin boşluk sayısı olmalı |
| `helm upgrade` hiçbir şey değiştirmiyor | Değeri `--set` ile değil `values.yaml`'da değiştirdiniz ve `-f` vermediniz |

### Bitirdiyseniz

**Gün sonu çıktısı:** Helm ile paketlenmiş, kaynak limitleri ve sağlık
kontrolleri tanımlı, kalıcı veriye sahip bir uygulamanız var.

Test ortamını temizleyin:

```bash
helm uninstall ctech-test -n ctech-test
kubectl delete namespace ctech-test
```

Yarın bu chart'ı pipeline'dan otomatik kuracak, GitOps'a bağlayacak ve
güvenlik taramaları ekleyeceksiniz.

Erken bitirdiyseniz: `values.yaml` için bir `values.schema.json` yazın.
`api.replicaSayisi` negatif verildiğinde `helm install`'ın hata verdiğini
gözleyin.
