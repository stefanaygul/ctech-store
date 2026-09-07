# Gün 7 · Modül 3 — Service discovery ve networking
## Lab: Service ve Ingress ile dış erişim

**Süre:** 40 dk · **Ön koşul:** Modül 2 labı (cluster'da çalışan uygulama)

### Modülden hatırlayın

- **Kubernetes ağ modeli:** her pod'un kendi IP'si vardır ve tüm pod'lar NAT olmadan birbirine erişir. Ama pod IP'leri kalıcı değildir.
- **Service** kalıcı bir adres ve isim verir. Arkasındaki pod'ları **label selector** ile bulur.
- **Endpoints/EndpointSlice** Service'in gerçekten hangi pod'lara yönlendirdiğini gösterir. Boşsa selector eşleşmiyordur.
- **ClusterIP** küme içi, **NodePort** düğüm portu üzerinden dışarı, **LoadBalancer** bulut yük dengeleyicisi, **Ingress** L7 yönlendirme.
- **Headless Service** (`clusterIP: None`) tek bir sanal IP vermez; DNS sorgusuna tüm pod IP'lerini döner.

### Ne yapacaksınız

Uygulamayı önce NodePort, sonra Ingress ile dışarı açacaksınız. Sonra
selector'ı bilerek bozup belirtiyi tanıyacak ve headless service'in normalden
farkını göreceksiniz.

### Başlamadan önce

```bash
kubectl -n ctech get pods
kubectl -n ctech get svc
```

Beş pod `Running`, dört Service görmelisiniz.

### Adımlar

#### 1. Service'in arkasında ne olduğunu görün

```bash
kubectl -n ctech get endpoints api
```

Beklenen — iki pod IP'si:

```
NAME   ENDPOINTS                         AGE
api    10.42.0.14:3000,10.42.0.15:3000   8m
```

Bu liste boşsa Service hiçbir yere yönlendirmiyor demektir. Bu labın en
önemli teşhis komutu budur.

> Yeni sürümlerde bu bilgi `EndpointSlice` nesnesinde tutulur:
> `kubectl -n ctech get endpointslices -l kubernetes.io/service-name=api`

Pod IP'leriyle karşılaştırın:

```bash
kubectl -n ctech get pods -l app=api -o wide
```

Bir pod'u silin ve endpoint listesinin değiştiğini görün:

```bash
kubectl -n ctech delete pod $(kubectl -n ctech get pods -l app=api -o jsonpath='{.items[0].metadata.name}')
kubectl -n ctech get endpoints api
```

Service adı ve ClusterIP hiç değişmedi; arkasındaki IP'ler değişti. Service'in
varlık sebebi tam olarak bu.

#### 2. NodePort ile açın

`k8s/50-web-nodeport.yaml` yazın:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web-nodeport
  namespace: ctech
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - name: http
      port: 8080
      targetPort: http
      nodePort: 30080
```

```bash
kubectl apply -f k8s/50-web-nodeport.yaml
kubectl -n ctech get svc web-nodeport
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:30080/
```

`200` görmelisiniz. Tarayıcıdan da açın: `http://<makinenizin-ip>:30080`

Üç port var, karıştırmayın:

| Alan | Ne anlatır |
|---|---|
| `nodePort: 30080` | Düğümün dış dünyaya açtığı port |
| `port: 8080` | Service'in küme içindeki portu |
| `targetPort: http` | Pod'un dinlediği port (isimle) |

**NodePort neden üretim çözümü değil?** Port aralığı 30000-32767 ile
sınırlıdır, port numarasını insanlar hatırlamak zorundadır, TLS sonlandırma
yoktur ve her yeni servis için yeni bir port ayırmanız gerekir.

#### 3. Ingress ile açın

`k8s/51-ingress.yaml` yazın. Gerekenler:

| Alan | Değer |
|---|---|
| `apiVersion` | `networking.k8s.io/v1` |
| `spec.ingressClassName` | `traefik` (k3s ile gelen controller) |
| `spec.rules[0].host` | `ctech.local` |
| `path` / `pathType` | `/` ve `Prefix` |
| `backend.service.name` / `port.number` | `web` / `8080` |

```bash
kubectl apply -f k8s/51-ingress.yaml
kubectl -n ctech get ingress
```

Ad çözümlemesi için `/etc/hosts` dosyanıza ekleyin:

```bash
echo "127.0.0.1 ctech.local" | sudo tee -a /etc/hosts
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: ctech.local' http://ctech.local/
```

`200` görmelisiniz.

Yanlış host adıyla deneyin:

```bash
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: baska.local' http://localhost/
```

`404` — Ingress kuralı yalnızca `ctech.local` için tanımlı. NodePort böyle
bir ayrım yapamaz; **Ingress L7'de çalıştığı için HTTP başlığına bakabilir.**

**Çalışma kâğıdına yazın:** Aynı cluster'da beş uygulama dışarı açılacak.
NodePort ile kaç port ayırmanız gerekir? Ingress ile kaç?

#### 4. TLS'in nerede sonlandığını konuşun

Üretimde Ingress'e sertifika bağlanır:

```yaml
spec:
  tls:
    - hosts: [ctech.ornek.com]
      secretName: ctech-tls
```

Bu durumda TLS **Ingress controller'da sonlanır**; controller ile pod
arasındaki trafik küme içinde düz HTTP'dir. Bunun kabul edilebilir olup
olmadığı ortamınıza bağlıdır — küme içi trafiği de şifrelemek isteyen
kurumlar service mesh kullanır.

Sertifikayı `cert-manager` otomatik yenileyebilir. Bugün kurmuyoruz, ama
Ingress'in TLS sonlandırma noktası olduğunu bilin.

#### 5. Selector'ı bilerek bozun

`k8s/30-api.yaml` içindeki **Service**'in selector'ını değiştirin:

```yaml
  selector:
    app: api-yanlis      # bilerek yanlis
```

```bash
kubectl apply -f k8s/30-api.yaml
```

#### 6. Belirtiyi gözleyin

```bash
kubectl -n ctech get svc api
kubectl -n ctech get endpoints api
kubectl -n ctech run test --rm -it --restart=Never --image=curlimages/curl -- \
  curl -s --max-time 5 http://api:3000/health
```

Gözlemleyin:

| Kontrol | Ne görüyorsunuz |
|---|---|
| `get svc` | Service var, ClusterIP atanmış, **her şey normal görünüyor** |
| `get endpoints` | `ENDPOINTS` sütunu `<none>` |
| `get pods` | Pod'lar `Running`, hiçbiri hatalı değil |
| curl | Zaman aşımı ya da bağlantı reddi |

**Bu belirti çok yanıltıcıdır.** Pod'lar sağlıklı, Service var, log temiz.
Tek ipucu boş endpoint listesi. Bu yüzden "Service'e bağlanamıyorum"
şikâyetinde ilk bakılacak yer `kubectl get endpoints`'tir.

Düzeltin:

```yaml
  selector:
    app: api
```

```bash
kubectl apply -f k8s/30-api.yaml
kubectl -n ctech get endpoints api
```

#### 7. Headless Service ile farkı görün

`k8s/52-api-headless.yaml`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: api-headless
  namespace: ctech
spec:
  clusterIP: None
  selector:
    app: api
  ports:
    - name: http
      port: 3000
      targetPort: http
```

```bash
kubectl apply -f k8s/52-api-headless.yaml
kubectl -n ctech run dns1 --rm -i --restart=Never --image=busybox:1.36 -- nslookup api
kubectl -n ctech run dns2 --rm -i --restart=Never --image=busybox:1.36 -- nslookup api-headless
```

Fark:

```
api            -> Address: 10.43.31.246          (tek sanal IP)
api-headless   -> Address: 10.42.0.14
                  Address: 10.42.0.15            (pod IP'lerinin hepsi)
```

Normal Service istemciden yük dengelemeyi gizler. Headless Service pod
listesini istemciye verir — istemci hangi pod'a gideceğine kendi karar eder.

Ne zaman gerekir? Veri tabanı cluster'ları (her düğüm birbirini adıyla
tanımalı), Kafka, Elasticsearch gibi kendi topolojisini bilen sistemler.
Gün 8'de StatefulSet ile birlikte tekrar karşınıza çıkacak.

#### 8. Commit edin

```bash
cd ~/ctech-store
git add k8s/
git commit -m "feat(k8s): nodeport, ingress ve headless service"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-07/dogrula.sh 3
```

Şunlara cevap verebilmelisiniz:

1. Pod silindiğinde Service'in ClusterIP'si neden değişmedi?
2. `get endpoints` boşsa hangi üç şeyi kontrol edersiniz?
3. Aynı düğümde iki uygulamayı 80. porttan yayınlamak istiyorsunuz. NodePort ile mümkün mü? Ingress ile?
4. TLS Ingress'te sonlanıyorsa, pod'a giden trafik şifreli mi?
5. Headless Service'i normal Service yerine ne zaman seçersiniz?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `get endpoints` boş | Selector ile pod label'ları uyuşmuyor |
| NodePort'a erişilemiyor | Güvenlik duvarı 30080'i kapatıyor |
| Ingress `404` | `Host` başlığı kuraldaki `host` ile aynı değil |
| Ingress `ADDRESS` boş | Controller ayakta değil: `kubectl -n kube-system get pods \| grep traefik` |
| `503 Service Unavailable` | Ingress doğru ama backend Service'in endpoint'i yok |
| DNS çözülmüyor | CoreDNS pod'u düşmüş: `kubectl -n kube-system get pods -l k8s-app=kube-dns` |

### Bitirdiyseniz

Bir sonraki labda beş bozuk manifest üzerinde teşhis pratiği yapacaksınız.

Erken bitirdiyseniz: Ingress'e ikinci bir kural ekleyin — `/api` yolu
doğrudan `api` Service'ine (port 3000) gitsin, `/` ise `web`'e. `pathType`
ve kural sırasının önemini gözleyin.
