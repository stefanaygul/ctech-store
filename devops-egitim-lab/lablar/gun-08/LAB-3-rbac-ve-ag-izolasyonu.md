# Gün 8 · Modül 3 — Yetkilendirme ve izolasyon
## Lab: Salt okunur kullanıcı ve sınırlı yetkili deploy hesabı

**Süre:** 30 dk · **Ön koşul:** Modül 2 labı

### Modülden hatırlayın

- **RBAC dört nesnedir:** `Role` (namespace içi yetki), `ClusterRole` (cluster geneli), `RoleBinding` ve `ClusterRoleBinding` (yetkiyi bir özneye bağlar).
- **Yetki toplanır, çıkarılamaz.** "Şunu yapamasın" diye bir kural yazamazsınız; yalnızca yapabileceklerini sayarsınız.
- **ServiceAccount** pod'ların kimliğidir. Pod bir ServiceAccount belirtmezse namespace'in `default` hesabını alır.
- **NetworkPolicy varsayılanı "her şey açık"tır.** Bir pod'a hiç politika uygulanmıyorsa herkese açıktır. Kapatmak için önce `deny-all` yazılır.
- **NetworkPolicy CNI tarafından uygulanır.** Uygulamayan bir CNI'da politika yazarsınız, hiçbir şey olmaz — sessizce.

### Ne yapacaksınız

İki servis hesabı üreteceksiniz: biri sadece okuyan, biri dağıtım yapabilen
ama sır okuyamayan. Sonra namespace'i varsayılan olarak kapatıp yalnızca
gereken yolları açacak ve izolasyonu kanıtlayacaksınız.

### Başlamadan önce

```bash
kubectl -n ctech get pods
kubectl auth can-i --list -n ctech | head -5
```

### Adımlar

#### 1. Salt okunur servis hesabı oluşturun

`k8s/70-rbac.yaml` yazın. Üç nesne:

| Nesne | İçerik |
|---|---|
| `ServiceAccount` | `ctech-okuyucu` |
| `Role` | `pods`, `services`, `configmaps` üzerinde `get`, `list`, `watch`; ayrıca `pods/log` üzerinde `get` |
| `RoleBinding` | Hesabı Role'e bağlar |

**`secrets` kaynağını bilerek listeye koymayın.** Modül 1'de "Secret'ı
koruyan şey RBAC'tır" demiştik; şimdi onu kuruyorsunuz.

```bash
kubectl apply -f k8s/70-rbac.yaml
```

#### 2. Yetkileri kanıtlayın

```bash
SA=system:serviceaccount:ctech:ctech-okuyucu
kubectl auth can-i get pods       --as=$SA -n ctech
kubectl auth can-i get pods/log   --as=$SA -n ctech
kubectl auth can-i delete pods    --as=$SA -n ctech
kubectl auth can-i get secrets    --as=$SA -n ctech
kubectl auth can-i get pods       --as=$SA -n kube-system
```

Beklenen: `yes`, `yes`, `no`, `no`, `no`.

Son satır önemli: `Role` namespace'e bağlıdır, başka namespace'te geçmez.
Cluster geneli yetki isteseydiniz `ClusterRole` + `ClusterRoleBinding`
gerekirdi.

Hesabın neler yapabildiğini toplu görün:

```bash
kubectl auth can-i --list --as=$SA -n ctech
```

#### 3. Sınırlı yetkili dağıtım hesabı oluşturun

Gün 9'da pipeline cluster'a deploy edecek. O pipeline'ın **cluster admin**
olmaması gerekir. Aynı dosyaya ekleyin:

| Nesne | İçerik |
|---|---|
| `ServiceAccount` | `ctech-dagitici` |
| `Role` | `apps/deployments` üzerinde `get,list,watch,update,patch`; `deployments/status` ve `replicasets` üzerinde okuma; `pods`, `pods/log`, `events` üzerinde okuma |
| `RoleBinding` | Hesabı Role'e bağlar |

Bilerek **dışarıda bırakılanlar**: `secrets`, `create`, `delete`.
Pipeline var olan bir Deployment'ın imajını günceller; yeni nesne yaratmaz,
hiçbir şey silmez.

```bash
kubectl apply -f k8s/70-rbac.yaml
SA=system:serviceaccount:ctech:ctech-dagitici
kubectl auth can-i patch deployments  --as=$SA -n ctech
kubectl auth can-i delete deployments --as=$SA -n ctech
kubectl auth can-i get secrets        --as=$SA -n ctech
kubectl auth can-i list nodes         --as=$SA
```

Beklenen: `yes`, `no`, `no`, `no`.

**Çalışma kâğıdına yazın:** Pipeline'ınız ele geçirilse, bu hesapla saldırgan
ne yapabilir ve ne yapamaz? `cluster-admin` olsaydı fark ne olurdu?

#### 4. Hesabı gerçekten kullanın

Bir pod'u bu hesapla çalıştırıp içeriden deneyin:

```bash
kubectl -n ctech run yetki-testi --rm -it --restart=Never \
  --image=bitnami/kubectl:latest \
  --overrides='{"spec":{"serviceAccountName":"ctech-okuyucu"}}' -- \
  sh -c 'kubectl get pods; echo "---"; kubectl get secrets'
```

`get pods` çalışır, `get secrets` `Forbidden` verir. Pod içindeki token
`/var/run/secrets/kubernetes.io/serviceaccount/token` yolunda otomatik
bağlanır.

> Servis hesabına ihtiyacı olmayan pod'lar için
> `automountServiceAccountToken: false` yazın. Ele geçirilen bir pod'un
> elinde API token'ı olmasın.

#### 5. Ağı varsayılan olarak kapatın

`k8s/80-networkpolicy.yaml` yazın. Dört politika:

| Politika | `podSelector` | İzin verir |
|---|---|---|
| `varsayilan-kapali` | `{}` (hepsi) | Hiçbir şey — sadece `policyTypes: [Ingress]` |
| `api-erisimi` | `app: api` | `app: web`'den 3000'e |
| `veri-katmani-erisimi` | `app in (postgres, redis)` | `app: api`'den 5432 ve 6379'a |
| `web-disari-acik` | `app: web` | Ingress controller namespace'inden 8080'e |

İlk politika kritiktir: `podSelector: {}` "bu namespace'teki her pod" demektir
ve hiç `ingress` kuralı olmadığı için hepsini kapatır. Sonraki politikalar
delik açar.

```bash
kubectl apply -f k8s/80-networkpolicy.yaml
kubectl -n ctech get netpol
```

#### 6. İzolasyonu kanıtlayın

Yetkisiz bir pod'dan redis'e erişmeyi deneyin:

```bash
kubectl -n ctech run yabanci --rm -i --restart=Never --image=busybox:1.36 \
  --labels='app=yabanci' -- \
  sh -c 'nc -z -w 3 redis 6379 && echo BAGLANDI || echo ENGELLENDI'
```

`ENGELLENDI` görmelisiniz.

Şimdi `app: api` etiketiyle deneyin:

```bash
kubectl -n ctech run sahte-api --rm -i --restart=Never --image=busybox:1.36 \
  --labels='app=api' -- \
  sh -c 'nc -z -w 3 redis 6379 && echo BAGLANDI || echo ENGELLENDI'
```

`BAGLANDI`. **NetworkPolicy label'a bakar, kimliğe değil.** Bir saldırgan
namespace'te pod oluşturabiliyorsa doğru label'ı koyup geçer. NetworkPolicy
ağ segmentasyonudur, kimlik doğrulama değildir; RBAC ile birlikte anlam kazanır.

Uygulamanın hâlâ çalıştığını doğrulayın:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:30080/
```

`200` almalısınız — açtığınız yollar yeterli.

#### 7. Yük üreticinin neden durduğunu anlayın

Modül 2'deki HPA testini şimdi tekrar çalıştırırsanız hiç ölçeklenmez.
Sebebi `api-erisimi` politikasının yalnızca `app: web`'e izin vermesidir;
yük üreteci pod'ları `app: yuk-ureteci` etiketli.

`api-erisimi` politikasına ikinci bir `from` girdisi ekleyin:

```yaml
        - podSelector:
            matchLabels:
              app: yuk-ureteci
```

```bash
kubectl apply -f k8s/80-networkpolicy.yaml
```

Gerçek üretimde bu istisna yazılmaz; yük testi aracı da politikada açıkça
tanımlanmış bir kimlikle çalışır. Ama buradaki asıl ders şu: **politikayı
sıkılaştırdığınızda çalışmayı bırakan şeylerin listesini önceden bilmezsiniz.**
Bu yüzden `deny-all` üretime doğrudan uygulanmaz; önce log modunda izlenir.

#### 8. Commit edin

```bash
cd ~/ctech-store
git add k8s/
git commit -m "feat(k8s): rbac hesaplari ve ag politikalari"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-08/dogrula.sh 3
```

Şunlara cevap verebilmelisiniz:

1. `Role` ile `ClusterRole` arasındaki fark nedir? Hangisi hangi durumda gerekir?
2. RBAC'ta "şunu yapamasın" kuralı yazabilir misiniz?
3. `varsayilan-kapali` politikasını yazmasaydınız diğer üçü işe yarar mıydı?
4. `app: api` etiketiyle pod açan biri redis'e erişebildi. Bu NetworkPolicy'nin hatası mı?
5. Dağıtım hesabına `delete` yetkisi vermemenin somut faydası nedir?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `auth can-i` hep `yes` diyor | `--as` yazmayı unuttunuz, kendi yetkinize bakıyorsunuz |
| NetworkPolicy yazdım, hiçbir şey değişmedi | CNI politikayı uygulamıyor; k3s'te varsayılan gelir, bazı CNI'larda gelmez |
| Uygulama tamamen erişilemez oldu | `varsayilan-kapali` yazdınız ama delikleri açmadınız |
| DNS çalışmıyor | Egress politikası yazdıysanız 53/UDP'yi kube-system'e açın |
| `Forbidden` ama Role doğru | RoleBinding `subjects` bölümünde namespace eksik olabilir |

### Bitirdiyseniz

Bir sonraki labda bütün bu manifestleri Helm ile paketleyeceksiniz.

Erken bitirdiyseniz: `varsayilan-kapali` politikasına `Egress` de ekleyin ve
uygulamanın DNS çözemediğini gözleyin. Sonra 53/UDP için kube-system'e
izin veren bir kural yazıp düzeltin.
