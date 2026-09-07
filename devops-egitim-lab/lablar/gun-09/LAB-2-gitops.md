# Gün 9 · Modül 2 — GitOps
## Lab: Argo CD, konfigürasyon reposu ve drift'in geri alınması

**Süre:** 45 dk · **Ön koşul:** Modül 1 labı

### Modülden hatırlayın

- **GitOps'ta git deposu istenen durumdur.** Cluster'a `kubectl apply` yapan bir pipeline değil, depoyu izleyip farkı kapatan bir controller vardır.
- **Push tabanlı CD**: pipeline cluster'a bağlanır. Cluster kimlik bilgisi CI sisteminde durur.
- **Pull tabanlı CD**: controller cluster'ın *içinde* durur ve depoyu okur. Cluster kimlik bilgisi dışarı çıkmaz.
- **Drift** cluster'ın depodan sapmasıdır. `selfHeal` bunu otomatik geri alır.
- **Sırlar GitOps'un çözülmemiş kısmıdır.** Şifresiz secret git'e konmaz; Sealed Secrets, External Secrets ya da SOPS gerekir.

### Ne yapacaksınız

Ayrı bir konfigürasyon deposu kuracak, Argo CD'yi bu depoyu izleyecek şekilde
ayarlayacak, elle yaptığınız bir değişikliğin geri alındığını göreceksiniz.
Sonra pipeline'ı GitOps'a bağlayacaksınız.

### Başlamadan önce

```bash
kubectl -n ctech get deploy
helm list -n ctech
```

### Adımlar

#### 1. Neden ikinci bir depo

Şu an dağıtım şöyle çalışıyor:

```
kod deposu -> pipeline -> helm upgrade -> cluster
```

Sorunlar:

| Soru | Bugünkü cevap |
|---|---|
| Üretimde şu an ne çalışıyor? | Cluster'a bakmak gerekir |
| Dün akşam ne dağıtıldı, kim yaptı? | Pipeline logları, 30 gün sonra silinir |
| Biri `kubectl edit` yaptıysa nasıl anlarız? | Anlayamayız |
| Cluster kimlik bilgisi nerede? | GitLab CI değişkenlerinde |

GitOps bu dördünü de değiştirir.

**Neden ayrı depo?** Uygulama deposu *ne çalışacağını*, konfigürasyon deposu
*nerede ve nasıl çalışacağını* anlatır. Yaşam döngüleri farklıdır: kodda
değişiklik olmadan ortam değişebilir. Ayrıca dağıtım yetkisi kod yazma
yetkisinden ayrılır — konfigürasyon deposuna merge yetkisi olan kişi
farklı olabilir.

#### 2. Argo CD'yi kurun

```bash
kubectl create namespace argocd
kubectl -n argocd apply --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
```

> `--server-side` gerekli: CRD tanımlarından biri `kubectl apply`'ın
> annotation boyut sınırını aşıyor. `--server-side` olmadan
> `metadata.annotations: Too long` hatası alırsınız.

Arayüze erişin:

```bash
kubectl -n argocd port-forward svc/argocd-server 8090:443 &
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d; echo
```

`https://localhost:8090` — kullanıcı `admin`.

#### 3. Konfigürasyon deposunu oluşturun

GitLab'da `<kullanıcı-adınız>-ctech-config` adında yeni bir proje açın.

```bash
cd ~
git clone http://gitlab.egitim.local/egitim/$USER-ctech-config.git
cd $USER-ctech-config
mkdir -p argocd uretim
```

Gün 8'de yazdığınız chart'ı buraya taşıyın:

```bash
cp -r ~/ctech-store/helm/ctech-store/* uretim/
```

`uretim/values.yaml` içinde üretim değerlerini ayarlayın:

```yaml
api:
  replicaSayisi: 2
  etiket: v1        # pipeline burayi guncelleyecek
  hpa:
    etkin: true
```

Bir `README.md` yazın ve şu üç soruya cevap verin: bu depo nedir, uygulama
kaynağı nerededir, kim ne zaman değiştirir.

```bash
git add -A && git commit -m "feat: uretim konfigurasyonu" && git push
```

#### 4. Argo CD Application'ını oluşturun

`argocd/uygulama.yaml` yazın:

| Alan | Değer |
|---|---|
| `kind` | `Application` (`argoproj.io/v1alpha1`) |
| `metadata.namespace` | `argocd` |
| `spec.source.repoURL` | Konfigürasyon deponuzun URL'i |
| `spec.source.path` | `uretim` |
| `spec.destination.namespace` | `ctech` |
| `spec.syncPolicy.automated.prune` | `true` |
| `spec.syncPolicy.automated.selfHeal` | `true` |
| `spec.syncOptions` | `CreateNamespace=true`, `ServerSideApply=true` |

İki alanın anlamını yazmadan geçmeyin:

- **`prune: true`** — depodan silinen kaynak cluster'dan da silinir. Bu
  olmadan GitOps yarımdır; depo tek gerçek kaynak sayılmaz.
- **`selfHeal: true`** — elle yapılan değişiklik geri alınır. Bu, "sadece
  bu seferlik `kubectl edit`" alışkanlığını mekanik olarak bitirir.

```bash
kubectl apply -f argocd/uygulama.yaml
kubectl -n argocd get application ctech-uretim
```

`SYNC STATUS` ve `HEALTH STATUS` sütunlarını izleyin.

#### 5. Mevcut Helm release'ini devredin

Şu an aynı nesneleri hem sizin `helm` kurulumunuz hem Argo CD yönetiyor.
Sizinkini bırakın:

```bash
helm uninstall ctech -n ctech --keep-history 2>/dev/null || true
kubectl -n argocd patch application ctech-uretim --type=merge \
  -p '{"operation":{"sync":{}}}'
kubectl -n ctech get pods
```

Bundan sonra `helm upgrade` çalıştırmayın; değişiklik konfigürasyon deposuna
commit edilerek yapılır.

#### 6. selfHeal'i kanıtlayın

Elle bir değişiklik yapın:

```bash
kubectl -n ctech scale deploy ctech-api --replicas=5
kubectl -n ctech get deploy ctech-api -w
```

Birkaç saniye içinde replica sayısı depodaki değere geri döner.

```bash
kubectl -n argocd get application ctech-uretim -o jsonpath='{.status.sync.status}'; echo
kubectl -n argocd get events -n argocd --sort-by=.lastTimestamp | tail -5
```

Şimdi doğru yoldan değiştirin:

```bash
cd ~/$USER-ctech-config
sed -i 's/replicaSayisi: 2/replicaSayisi: 3/' uretim/values.yaml
git commit -am "chore: uretimde 3 replica" && git push
```

Argo CD varsayılan olarak üç dakikada bir yoklar; beklemek istemezseniz
arayüzden **Refresh** deyin.

```bash
kubectl -n ctech get deploy ctech-api
```

**Çalışma kâğıdına yazın:** `kubectl scale` ile yaptığınız değişiklik geri
alındı ama `git log`'a hiçbir şey yazılmadı. Bu iyi mi kötü mü? Bu değişikliği
yapan kişi ne öğrenir?

#### 7. Push ile pull farkını konuşun

Az önce iki modeli de kullandınız. Farkı yazın:

| | Push (Gün 6'daki `deploy:sunucu`) | Pull (Argo CD) |
|---|---|---|
| Kim başlatır | Pipeline | Cluster içindeki controller |
| Cluster kimlik bilgisi nerede | **CI sisteminde** | Cluster'ın içinde, dışarı çıkmaz |
| Ağ yönü | CI → cluster (cluster dışarıdan erişilebilir olmalı) | Cluster → git (giden bağlantı yeter) |
| Drift tespiti | Yok | Sürekli |
| CI ele geçirilirse | Saldırgan cluster'a erişir | Saldırgan yalnızca depoya commit atabilir (ve bu görünür) |

Son satır GitOps'un en güçlü güvenlik argümanıdır. Push modelinde CI
sunucunuz cluster'ınızın anahtarını tutar; pull modelinde tutmaz.

Buna karşılık: pull modelinde deponuza merge yetkisi olan kişi üretimi
değiştirebilir. Koruma noktası CI'dan **merge request onayına** kayar.

#### 8. Sırlar sorununu ele alın

Konfigürasyon deponuzda ne var, bakın:

```bash
grep -rn "DB_PASSWORD\|PAYMENT" ~/$USER-ctech-config/uretim/values.yaml
```

Parola düz metin, git'te, geçmişiyle birlikte. Bu **kabul edilemez** ama
GitOps'un doğal sonucudur: her şey git'te olacaksa sırlar da git'te olacak.

Üç yaygın çözüm:

| Yaklaşım | Nasıl çalışır | Bedeli |
|---|---|---|
| **Sealed Secrets** | Cluster'daki controller'ın public key'iyle şifrelersiniz; git'e şifreli hali girer, yalnızca o cluster açabilir | Cluster'a bağımlı; anahtar kaybolursa sırlar açılamaz |
| **External Secrets Operator** | Git'e yalnızca *referans* girer; gerçek değer Vault / AWS Secrets Manager'dan çekilir | Ek altyapı |
| **SOPS + age/KMS** | Dosya şifreli commit edilir, çözme anahtarı ayrı yönetilir | Anahtar dağıtımı elle |

Bu labda kurmuyoruz, ama `uretim/README.md` içine **hangisini seçeceğinizi
ve neden** yazın. Bu bir mimari karardır ve ekipçe verilir.

Geçici bir azaltma olarak sırrı depodan çıkarıp cluster'da elle tutabilirsiniz:

```bash
kubectl -n ctech create secret generic ctech-api-gizli \
  --from-literal=DB_PASSWORD=ctech \
  --from-literal=PAYMENT_API_KEY=ctech-egitim-sahte-odeme-anahtari \
  --dry-run=client -o yaml | kubectl apply -f -
```

Sonra chart'ta Secret üretimini kapatın (`values.yaml` içinde bir anahtarla)
ve Argo CD'nin bu Secret'ı yönetmemesini sağlayın. Aksi halde `prune: true`
onu siler.

#### 9. Pipeline'ı GitOps'a bağlayın

Pipeline artık cluster'a dokunmayacak. Yaptığı tek şey, yeni imaj etiketini
konfigürasyon deposuna yazmak olacak.

`.gitlab-ci.yml` içine `gitops` aşaması ve şu işi yapan bir job ekleyin:

1. Konfigürasyon deposunu klonla (deploy token ile)
2. `uretim/values.yaml` içindeki `etiket:` değerini `$CI_COMMIT_SHORT_SHA` yap
3. Commit et ve push et

```yaml
gitops:etiket-guncelle:
  stage: gitops
  image: alpine/git:latest
  rules:
    - if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'
  script:
    - git clone "https://gitops:${KONFIG_REPO_TOKEN}@gitlab.egitim.local/egitim/${KATILIMCI}-ctech-config.git" konfig
    - cd konfig
    - sed -i "s|^\( *etiket:\).*|\1 ${CI_COMMIT_SHORT_SHA}|" uretim/values.yaml
    - git config user.email "ci@egitim.local" && git config user.name "pipeline"
    - git diff --quiet || git commit -am "chore(deploy): api ${CI_COMMIT_SHORT_SHA}"
    - git push origin main
```

`KONFIG_REPO_TOKEN` için konfigürasyon deposunda bir **Project Access Token**
üretin (`write_repository` kapsamı yeterlidir) ve uygulama deposunda CI
değişkeni olarak tanımlayın.

Eski `deploy:sunucu` job'ını silmeyin ama `when: manual` bırakın —
Gün 6'daki sunucu dağıtımı hâlâ geçerli bir yol.

#### 10. Uçtan uca deneyin

```bash
cd ~/ctech-store
./surumler/surum-uygula.sh v2
git add -A && git commit -m "feat(ui): v2" && git push origin main
```

Zinciri izleyin:

1. Uygulama pipeline'ı çalışır, `:$CI_COMMIT_SHORT_SHA` etiketli imaj üretir
2. `gitops:etiket-guncelle` konfigürasyon deposuna commit atar
3. Argo CD farkı görür ve senkronize eder
4. Pod'lar yeni imajla değişir

```bash
kubectl -n argocd get application ctech-uretim
kubectl -n ctech get pods -l app=api -o jsonpath='{.items[0].spec.containers[0].image}'; echo
cd ~/$USER-ctech-config && git log --oneline -3
```

Son komut, GitOps'un asıl kazanımını gösterir: **üretime ne çıktığının
tam kaydı bir git geçmişidir.**

#### 11. Commit edin

```bash
cd ~/ctech-store
git add .gitlab-ci.yml
git commit -m "feat(cd): dagitimi gitops'a devret"
git push origin main
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-09/dogrula.sh 2
```

Şunlara cevap verebilmelisiniz:

1. `prune: false` bıraksaydınız GitOps'un hangi vaadi kırılırdı?
2. CI sunucunuz ele geçirildi. Push ve pull modelinde saldırgan ne yapabilir?
3. Argo CD üç dakikada bir yokluyor. Bu gecikme sorun mu? Nasıl kısaltılır?
4. Konfigürasyon deposundaki düz metin parola için hangi çözümü seçtiniz ve neden?
5. `selfHeal` açıkken acil bir üretim müdahalesi nasıl yapılır?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `metadata.annotations: Too long` | `--server-side` kullanmadınız |
| Application `Unknown` | Depo URL'i yanlış ya da Argo CD depoya erişemiyor |
| `ComparisonError: authentication required` | Özel depo için Argo CD'ye kimlik tanımlanmalı |
| Sürekli `OutOfSync` | Chart bir alanı her render'da farklı üretiyor (timestamp gibi) |
| Secret sürekli siliniyor | `prune: true` ve Secret depoda yok; `argocd.argoproj.io/sync-options: Prune=false` ekleyin |
| Pipeline push edemiyor | Token kapsamı `write_repository` değil ya da dal korumalı |

### Bitirdiyseniz

Bir sonraki labda güvenlik katmanlarını haritalayacaksınız.

Erken bitirdiyseniz: konfigürasyon deposunda `main` dalını koruyun ve
doğrudan push'u kapatın. Pipeline'ın push edemediğini görün, sonra bir
merge request açacak şekilde değiştirin. Üretime giden her değişikliğin
gözden geçirilmesi böyle sağlanır.
