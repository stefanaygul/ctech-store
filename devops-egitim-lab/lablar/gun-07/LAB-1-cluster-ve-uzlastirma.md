# Gün 7 · Modül 1 — Kubernetes mimarisi ve çalışma mantığı
## Lab: Cluster'ı ayağa kaldırma ve uzlaştırma döngüsünü görme

**Süre:** 35 dk · **Ön koşul:** Gün 6 tamamlanmış

### Modülden hatırlayın

- **Control plane** kararı verir: `kube-apiserver` (tek yazma noktası), `etcd` (durumun tutulduğu yer), `kube-scheduler` (pod'a düğüm seçer), `kube-controller-manager` (farkı kapatır).
- **Node** işi yapar: `kubelet` (pod'ları çalıştırır), `kube-proxy` (servis trafiğini yönlendirir), container runtime.
- **Her nesnede `spec` ve `status` ayrı durur.** `spec`'i siz yazarsınız, `status`'u controller yazar.
- **Uzlaştırma döngüsü**: controller sürekli `spec` ile `status`'u karşılaştırır ve farkı kapatır. Kubernetes'in tamamı budur.
- **Declarative**: "3 tane çalışsın" dersiniz, sorumluluk controller'dadır. **Imperative**: "şu pod'u yarat" dersiniz, sorumluluk sizdedir.

### Ne yapacaksınız

Cluster'ı ayağa kaldıracak, bileşenlerini gerçekten göreceksiniz. Sonra
uzlaştırma döngüsünü bozmayı deneyip başaramayacaksınız — bu labın asıl amacı.

### Başlamadan önce

```bash
kubectl version --client
```

### Adımlar

#### 1. Cluster'ı kurun

```bash
sudo ~/lab/lablar/gun-07/cozum/k3s-kur.sh --egitmen-ip <EGITMEN-IP> --kullanici $USER
```

Betik idempotenttir; ikinci çalıştırma yalnızca yapılandırmayı tazeler.
İçinde ne yaptığını görmek isterseniz `--help` ile bakın.

```bash
kubectl get nodes
```

Beklenen:

```
NAME       STATUS   ROLES                  AGE   VERSION
katilimci  Ready    control-plane,master   1m    v1.31.4+k3s1
```

`NotReady` ise bir dakika bekleyin; ağ eklentisi ayağa kalkıyordur.

#### 2. Control plane bileşenlerini görün

```bash
kubectl get pods -n kube-system
```

k3s'te bileşenlerin bir kısmı tek süreç içindedir; yönetilen bir cluster'da
(EKS, AKS, GKE) control plane pod'larını hiç göremezsiniz — bulut sağlayıcısı
işletir. Kendi kurduğunuz cluster'da hepsi görünür.

Hangisinin ne yaptığını eşleştirin:

| Bileşen | Soru | Cevap veren |
|---|---|---|
| `kube-apiserver` | Bu nesneyi yazabilir miyim? | Yetkilendirme, doğrulama, etcd'ye yazma |
| `etcd` | Şu an istenen durum ne? | Tüm cluster durumunun tek kaynağı |
| `kube-scheduler` | Bu pod nerede çalışsın? | Kaynak, affinity, taint değerlendirmesi |
| `kube-controller-manager` | İstenen ile gerçekleşen aynı mı? | Uzlaştırma |
| `kubelet` | Bu düğümde ne çalışmalı? | Container runtime'a talimat |
| `kube-proxy` / CNI | Trafik hangi pod'a gitsin? | Servis ve ağ kuralları |
| `coredns` | `postgres` hangi IP? | Küme içi DNS |

#### 3. API nesnesinin anatomisini görün

Geçici bir nesne oluşturun:

```bash
kubectl create namespace anatomi
kubectl -n anatomi create deployment ornek --image=registry.k8s.io/pause:3.9 --replicas=2
```

Yazdığınız ile cluster'ın döndürdüğünü karşılaştırın:

```bash
kubectl -n anatomi get deploy ornek -o yaml | head -40
```

Dört bölüm arayın:

| Alan | Kim yazar | Ne anlatır |
|---|---|---|
| `apiVersion` | Siz | Hangi API grubu ve sürümü |
| `kind` | Siz | Nesne türü |
| `metadata` | Siz + cluster | Ad, namespace, label, ayrıca `uid`, `creationTimestamp` |
| `spec` | **Siz** | İstenen durum |
| `status` | **Controller** | Gerçekleşen durum |

Sadece bu ikisine bakın:

```bash
kubectl -n anatomi get deploy ornek -o jsonpath='{.spec.replicas}'; echo
kubectl -n anatomi get deploy ornek -o jsonpath='{.status.readyReplicas}'; echo
```

**`status` alanını elle değiştirmeye çalışmayın** — controller bir sonraki
döngüde geri yazar. Bu bir kısıt değil, tasarımın kendisi.

#### 4. Uzlaştırma döngüsünü bozmayı deneyin

Eğitmen demosunu izleyin, sonra kendiniz yapın:

```bash
~/lab/lablar/gun-07/demo/01-uzlastirma-dongusu.sh
```

Kendiniz deneyin:

```bash
# Bir pod'u silin
kubectl -n anatomi delete pod $(kubectl -n anatomi get pods -o jsonpath='{.items[0].metadata.name}')
kubectl -n anatomi get pods
```

Sayı yine 2. Yeni pod'un `AGE` değeri diğerinden küçük.

Şimdi daha derinden bozmayı deneyin — ReplicaSet'i doğrudan küçültün:

```bash
RS=$(kubectl -n anatomi get rs -o jsonpath='{.items[0].metadata.name}')
kubectl -n anatomi scale rs $RS --replicas=1
kubectl -n anatomi get rs $RS
```

Birkaç saniye sonra tekrar bakın: `replicas` yine 2. Deployment controller
ReplicaSet'i düzeltti.

Zinciri görün:

```bash
kubectl -n anatomi get events --sort-by=.lastTimestamp | tail -8
```

**Çalışma kâğıdına yazın:** `kubectl delete pod` çalıştırdığınızda pod'u kim
geri getirdi? `kubectl` mi, siz mi, yoksa başka bir şey mi?

#### 5. Imperative ile declarative farkını yaşayın

Çıplak bir pod oluşturun:

```bash
kubectl -n anatomi run yalnız --image=registry.k8s.io/pause:3.9
kubectl -n anatomi delete pod yalnız
kubectl -n anatomi get pods
```

Geri gelmedi. Onu yöneten bir controller yoktu.

**Kural:** Üretimde çıplak Pod çalıştırılmaz. Pod'un bir sahibi olmalıdır:
Deployment, StatefulSet, DaemonSet, Job ya da CronJob.

Temizleyin:

```bash
kubectl delete namespace anatomi
```

#### 6. Registry erişimini kanıtlayın

Cluster'ın Gün 3'te kurduğunuz registry'den imaj çekebildiğini doğrulayın:

```bash
kubectl create namespace registry-testi
kubectl -n registry-testi run imaj-testi \
  --image=registry.egitim.local:5050/egitim/$USER-ctech-store/api:v1 \
  --restart=Never --command -- sleep 30
kubectl -n registry-testi get pod imaj-testi -w
```

`Running` görmelisiniz. `ErrImagePull` ya da `ImagePullBackOff` alıyorsanız:

```bash
kubectl -n registry-testi describe pod imaj-testi | tail -12
```

En sık iki sebep: registry TLS'siz olduğu halde `registries.yaml` yazılmamış,
ya da imaj etiketi cluster'ın bildiği adla aynı değil.

```bash
kubectl delete namespace registry-testi
```

#### 7. Kendi kısayollarınızı kurun

Bugün ve önümüzdeki üç gün çok `kubectl` yazacaksınız:

```bash
echo 'alias k=kubectl' >> ~/.bashrc
echo 'alias kn="kubectl -n ctech"' >> ~/.bashrc
source ~/.bashrc
kubectl completion bash | sudo tee /etc/bash_completion.d/kubectl >/dev/null
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-07/dogrula.sh 1
```

Şunlara cevap verebilmelisiniz:

1. `spec` ile `status` arasındaki farkı kim kapatır?
2. ReplicaSet'i elle küçülttüğünüzde neden geri büyüdü? Hangi controller müdahale etti?
3. Yönetilen bir cluster'da (EKS/AKS) `kubectl get pods -n kube-system` neden control plane bileşenlerini göstermez?
4. `kubectl run` ile oluşturduğunuz pod silinince neden geri gelmedi?
5. `etcd` düşerse ne olur? Çalışan pod'lar durur mu?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `The connection to the server localhost:8080 was refused` | `~/.kube/config` yok; kurulum betiği kullanıcı ayarını yapmamış |
| Düğüm `NotReady` | CNI henüz hazır değil; bir dakika bekleyin |
| `ErrImagePull` | `registries.yaml` yazılmamış ya da registry ayakta değil |
| `Forbidden` hataları | Yanlış kubeconfig kullanıyorsunuz |
| `kubectl get nodes` boş | Farklı bir cluster'a bakıyorsunuz: `kubectl config current-context` |

### Bitirdiyseniz

Bir sonraki labda uygulamanızı bu cluster'da çalıştıracaksınız.

Erken bitirdiyseniz: `kubectl api-resources | head -30` çalıştırın. Kaç farklı
nesne türü olduğuna bakın ve `NAMESPACED` sütununun `false` olduğu birkaçını
bulun — bunlar cluster geneli nesnelerdir ve Modül 3'te işinize yarayacak.
