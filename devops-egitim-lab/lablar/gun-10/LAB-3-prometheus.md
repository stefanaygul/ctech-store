# Gün 10 · Modül 3 — Metrikler ve Prometheus
## Lab: İzleme altyapısı ve uygulama metriklerinin toplanması

**Süre:** 40 dk · **Ön koşul:** Modül 2 labı

### Modülden hatırlayın

- **Prometheus çeker (pull), beklemez (push).** Hedef listesini keşfeder, `/metrics` uç noktalarını periyodik olarak toplar.
- **Dört metrik türü:** counter (yalnızca artar), gauge (iner çıkar), histogram (kova bazlı dağılım), summary.
- **RED metodu servisler için:** Rate (istek/sn), Errors (hata oranı), Duration (gecikme).
- **USE metodu kaynaklar için:** Utilization (doluluk), Saturation (kuyruk), Errors.
- **Four Golden Signals:** gecikme, trafik, hata, doygunluk. RED ve USE'un birleşimi gibidir.
- **Ortalama yalanır.** p95 ve p99 bakılır; ortalama gecikme, kullanıcıların yaşadığı gecikme değildir.

### Ne yapacaksınız

Prometheus'u kuracak, uygulamanızı toplanabilir hale getirecek ve sabahki
olayı bu sefer **metrikle** göreceksiniz. Yolda, Gün 8'de kurduğunuz ağ
politikasının sizi engellediğini keşfedeceksiniz.

### Başlamadan önce

```bash
kubectl -n ctech run mtest --rm -i --restart=Never --image=curlimages/curl:8.11.1 --labels='app=web' -- \
  curl -s http://ctech-api:3000/metrics | head -5
```

Uygulama zaten metrik yayıyor. Kimse toplamıyor.

### Adımlar

#### 1. Prometheus'u kurun

`izleme/10-prometheus-rbac.yaml` yazın: ServiceAccount, ClusterRole
(`nodes`, `services`, `endpoints`, `pods` üzerinde `get,list,watch`),
ClusterRoleBinding.

**Neden cluster geneli yetki?** Prometheus hedeflerini Kubernetes API'sinden
keşfeder. Elle hedef listesi yazmak, her yeni pod'da listeyi güncellemek
demektir; ölçeklenmez.

`izleme/11-prometheus-config.yaml` — toplama yapılandırması:

```yaml
    scrape_configs:
      - job_name: ctech-pods
        kubernetes_sd_configs:
          - role: pod
        relabel_configs:
          # Yalnizca prometheus.io/scrape="true" isaretli pod'lar
          - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
            action: keep
            regex: "true"
          - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
            target_label: __metrics_path__
            regex: (.+)
          - source_labels: [__address__, __meta_kubernetes_pod_annotation_prometheus_io_port]
            action: replace
            regex: ([^:]+)(?::\d+)?;(\d+)
            replacement: $1:$2
            target_label: __address__
          - source_labels: [__meta_kubernetes_pod_name]
            target_label: pod
          - source_labels: [__meta_kubernetes_namespace]
            target_label: namespace
```

`izleme/12-prometheus.yaml` — Deployment ve Service.

```bash
kubectl apply -f izleme/
kubectl -n izleme rollout status deploy/prometheus
```

#### 2. Uygulamayı toplanabilir yapın

Prometheus **annotation** arıyor. Helm chart'ınızda `api.izleme.etkin`
anahtarı bunu ekliyor:

```yaml
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: "3000"
        prometheus.io/path: "/metrics"
```

Açın:

```bash
helm upgrade ctech helm/ctech-store -n ctech --reuse-values --set api.izleme.etkin=true
kubectl -n ctech rollout status deploy/ctech-api
```

#### 3. Hedeflerin toplandığını doğrulayın

```bash
kubectl -n izleme port-forward svc/prometheus 9090:9090 &
curl -s 'http://localhost:9090/api/v1/targets?state=active' | python3 -c "
import sys,json
for t in json.load(sys.stdin)['data']['activeTargets']:
    print(' ', t['labels'].get('job'), t['labels'].get('pod',''), '->', t['health'])"
```

**Beklediğinizi görmeyeceksiniz:**

```
  ctech-pods ctech-api-5d9f7665f9-nvvrv -> down
  ctech-pods ctech-api-5d9f7665f9-mg7wj -> down
  prometheus                            -> up
```

`lastError` alanına bakın:

```bash
curl -s 'http://localhost:9090/api/v1/targets?state=active' | python3 -c "
import sys,json
for t in json.load(sys.stdin)['data']['activeTargets']:
    if t['health'] != 'up': print(t.get('lastError'))"
```

`context deadline exceeded` — bağlantı zaman aşımına uğruyor.

#### 4. Neden ulaşamadığını bulun

Uygulama sağlıklı, `/metrics` çalışıyor (başlamadan önce doğruladınız).
O zaman sorun ağda.

```bash
kubectl -n ctech get netpol
kubectl -n ctech get netpol api-erisimi -o jsonpath='{.spec.ingress[0].from}' | python3 -m json.tool
```

Gün 8 Modül 3'te namespace'i varsayılan olarak kapattınız ve yalnızca
`app: web` yolunu açtınız. Prometheus `izleme` namespace'inde; ona hiç
yol yok.

**Bu arızanın hiçbir logda yazmadığına dikkat edin.** Prometheus "zaman
aşımı" diyor, uygulama hiçbir şey demiyor, NetworkPolicy sessizce paket
düşürüyor. Sıkılaştırılmış bir ağa yeni bileşen eklerken her seferinde
yaşanacak şey budur.

Yol açın. `k8s/85-netpol-izleme.yaml` yazın:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: metrik-toplama
  namespace: ctech
spec:
  podSelector:
    matchLabels:
      app: api
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              ad: izleme
      ports:
        - protocol: TCP
          port: 3000
```

**`namespaceSelector` label'a bakar, isme değil.** Namespace'inizi
etiketleyin:

```bash
kubectl label namespace izleme ad=izleme --overwrite
kubectl apply -f k8s/85-netpol-izleme.yaml
```

Bir dakika içinde hedefler `up` olur:

```bash
curl -s 'http://localhost:9090/api/v1/targets?state=active' | python3 -c "
import sys,json
for t in json.load(sys.stdin)['data']['activeTargets']:
    print(' ', t['labels'].get('job'), t['labels'].get('pod',''), '->', t['health'])"
```

#### 5. RED metriklerini sorgulayın

Trafik üretin:

```bash
for i in $(seq 1 40); do curl -s -o /dev/null http://localhost:30080/api/products; done
```

**Rate** — saniyedeki istek sayısı:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=sum(rate(ctech_http_requests_total[5m]))' \
  | python3 -c "import sys,json;print('istek/sn:', json.load(sys.stdin)['data']['result'])"
```

**Errors** — 5xx oranı:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=sum(rate(ctech_http_requests_total{status=~"5.."}[5m])) / sum(rate(ctech_http_requests_total[5m]))' \
  | python3 -c "import sys,json;r=json.load(sys.stdin)['data']['result'];print('hata orani:', r[0]['value'][1] if r else 0)"
```

**Duration** — p95 gecikme:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=histogram_quantile(0.95, sum(rate(ctech_http_request_duration_seconds_bucket[5m])) by (le))' \
  | python3 -c "import sys,json;r=json.load(sys.stdin)['data']['result'];print('p95:', r[0]['value'][1], 'sn')"
```

Ortalamayla karşılaştırın:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=sum(rate(ctech_http_request_duration_seconds_sum[5m])) / sum(rate(ctech_http_request_duration_seconds_count[5m]))' \
  | python3 -c "import sys,json;r=json.load(sys.stdin)['data']['result'];print('ortalama:', r[0]['value'][1], 'sn')"
```

İkisi arasındaki farkı not edin. **Ortalama, en yavaş isteklerin varlığını
gizler.** SLO'lar bu yüzden p95 veya p99 üzerinden yazılır.

#### 6. RED, USE ve Golden Signals'ı ayırt edin

`izleme/METRIK-NOTU.md` dosyasına tabloyu **siz** doldurun:

| Metod | Neyi ölçer | Ctech Store'da hangi sorgu |
|---|---|---|
| **RED** — Rate | Servise gelen istek hızı | `sum(rate(ctech_http_requests_total[5m]))` |
| **RED** — Errors | Başarısız istek oranı | |
| **RED** — Duration | Gecikme dağılımı | |
| **USE** — Utilization | Kaynağın ne kadarı kullanılıyor | `rate(container_cpu_usage_seconds_total[5m])` |
| **USE** — Saturation | Kuyruğa giren iş var mı | Node.js event loop lag |
| **USE** — Errors | Kaynak seviyesi hatalar | OOMKill sayısı |

**Ayrım:** RED **servisi** dışarıdan ölçer (kullanıcının yaşadığı şey).
USE **kaynağı** içeriden ölçer (neden yaşadığı şey). İkisi de gerekir:
RED size sorun olduğunu, USE nedenini söyler.

**Four Golden Signals** (Google SRE): gecikme, trafik, hata, doygunluk.
İlk üçü RED'dir, dördüncüsü USE'tan gelir.

Doygunluğu Ctech Store'da ölçün:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=ctech_nodejs_eventloop_lag_p99_seconds' \
  | python3 -c "import sys,json;r=json.load(sys.stdin)['data']['result'];print('event loop lag p99:', [x['value'][1] for x in r])"
```

Node.js tek iş parçacıklıdır; event loop gecikmesi doygunluğun doğrudan
göstergesidir. Bu değer büyürse CPU limitiniz yetmiyordur.

#### 7. Exporter kavramını görün

Uygulamanız kendi metriğini yayıyor. Peki PostgreSQL? Redis? Kendileri
Prometheus formatı bilmezler.

**Exporter** bunu çözer: yanda çalışan küçük bir süreç, hedef sistemin
kendi arayüzünden veri okur ve `/metrics` olarak yayınlar.

| Exporter | Ne toplar |
|---|---|
| `node-exporter` | Düğüm CPU, bellek, disk, ağ (USE metodunun kaynağı) |
| `postgres-exporter` | Bağlantı sayısı, yavaş sorgu, replikasyon gecikmesi |
| `redis-exporter` | Bellek, tahliye (eviction), isabet oranı |
| `blackbox-exporter` | Dışarıdan HTTP/TCP erişilebilirlik |
| `kube-state-metrics` | Deployment, pod, PVC durumları |

Bu labda kurmuyoruz. `izleme/METRIK-NOTU.md` sonuna yazın: bugün
kuramadığınız hangi exporter, hangi somut soruyu cevaplardı?

İpucu: "Veri tabanı bağlantı havuzu doldu mu?" sorusunu bugünkü
metriklerinizle cevaplayabiliyor musunuz?

#### 8. Sabahki olayı metrikle görün

Modül 2'de bir olay çözdünüz. Aynı olayı şimdi metriklerle görün:

```bash
~/lab/senaryolar/olay-senaryosu/baslat.sh
```

Hata oranına ve p95'e tekrar bakın:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=sum(rate(ctech_http_requests_total{status=~"5.."}[5m])) / sum(rate(ctech_http_requests_total[5m]))' \
  | python3 -c "import sys,json;r=json.load(sys.stdin)['data']['result'];print('hata orani:', r[0]['value'][1] if r else 0)"

curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=sum by (route) (rate(ctech_http_requests_total{status=~"5.."}[5m]))' \
  | python3 -c "
import sys,json
for x in json.load(sys.stdin)['data']['result']:
    print(' ', x['metric'].get('route'), x['value'][1])"
```

Sabah aynı bilgiye ulaşmak için log satırlarını elle saymıştınız. Şimdi
tek sorgu, üstelik **hangi uç noktada** olduğunu da söylüyor.

**Çalışma kâğıdına yazın:** Metrik olayı log'dan daha hızlı gösterdi. Peki
metrik, log'un verdiği hangi bilgiyi vermiyor? (İpucu: sabahki kök nedeni
metrikten bulabilir miydiniz?)

Arızayı durdurun:

```bash
~/lab/senaryolar/olay-senaryosu/durdur.sh
```

#### 9. Commit edin

```bash
cd ~/ctech-store
git add izleme/ k8s/85-netpol-izleme.yaml
git commit -m "feat(izleme): prometheus, metrik toplama ve ag yolu"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-10/dogrula.sh 3
```

Şunlara cevap verebilmelisiniz:

1. Prometheus hedeflerini nasıl buluyor? Elle liste yazsaydınız ne olurdu?
2. Hedefler DOWN'dı ve hiçbir logda sebep yazmıyordu. Nasıl teşhis ettiniz?
3. `namespaceSelector` neden namespace adını değil label'ını kullanır?
4. Ortalama gecikme 8 ms, p95 40 ms. Kullanıcı hangisini yaşıyor?
5. RED ile USE arasındaki fark nedir? Hangisi "neden" sorusuna cevap verir?
6. Counter'a `rate()` uygulamadan bakarsanız ne görürsünüz?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| Hedef listesi boş | Pod annotation'ları yok; `api.izleme.etkin=true` |
| Hedef `down`, `context deadline exceeded` | NetworkPolicy engelliyor |
| Hedef `down`, `connection refused` | Port yanlış; `prometheus.io/port` ile container portu aynı mı |
| `histogram_quantile` boş dönüyor | Hiç istek gelmemiş; `_bucket` serisi yok |
| Metrik adları farklı | Uygulama öneki kullanıyor: `ctech_` |
| Prometheus `Forbidden` logları | ClusterRole eksik |

### Bitirdiyseniz

Son labda bu metrikleri dashboard'a ve alarma dönüştüreceksiniz.

Erken bitirdiyseniz: `kube-state-metrics`'i kurun ve
`kube_deployment_status_replicas_unavailable` sorgusuyla hangi
deployment'ların eksik replica ile çalıştığını bulun.
