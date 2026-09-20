# Gun 10 - Komut ozeti

## Istio
```
istioctl install --set profile=demo -y
kubectl label namespace <ns> istio-injection=enabled     # sadece YENI pod'lar; mevcutlari yenileyin
kubectl -n <ns> delete pod -l app=<uygulama>              # (Argo varsa rollout restart yerine)
kubectl -n <ns> logs <pod> -c istio-proxy                 # sidecar access log
kubectl -n <ns> exec <pod> -c istio-proxy -- curl -s localhost:15020/stats/prometheus | grep istio_requests_total
istioctl dashboard kiali | prometheus | grafana | jaeger
```
## Loglar (LogQL)
```
{namespace="uretim", container=~"uygulama|frontend"} | json
{namespace="uretim", container=~"uygulama|frontend"} | json | seviye="error"
{namespace="uretim", container=~"uygulama|frontend"} | json | istek_id="<id>"
{namespace="uretim", container=~"uygulama|frontend"} | json | trace_id="<id>"
```
## Metrikler (PromQL)
```
sum(rate(istio_requests_total{reporter="destination"}[5m])) by (destination_service)
sum(rate(istio_requests_total{reporter="destination", response_code=~"5.."}[5m])) by (destination_service) / sum(rate(istio_requests_total{reporter="destination"}[5m])) by (destination_service)
histogram_quantile(0.99, sum(rate(istio_request_duration_milliseconds_bucket{reporter="destination"}[5m])) by (le, destination_service))
```
## Uyari kurali iskeleti
```
- alert: YuksekHataOrani
  expr: <hata orani sorgusu> > 0.05
  for: 5m
  labels: { severity: kritik }
  annotations: { ozet: "...", etki: "...", ilk_adim: "..." }
```
## Iz basliklari (uygulamanin kopyalamasi gereken)
x-request-id, x-b3-traceid, x-b3-spanid, x-b3-parentspanid, x-b3-sampled, traceparent, tracestate
