# PromQL / LogQL sorgulari (Demo 5-8, genis uygulama)

## Metrik (Prometheus, http://localhost:9090)

Ham sayac (TUZAK: surekli artan cizgi, anlamsiz):
    istio_requests_total{reporter="destination", destination_service=~"web.*"}

Istek hizi (saniyede istek, servis bazinda):
    sum(rate(istio_requests_total{reporter="destination"}[5m])) by (destination_service)

Hata orani (5xx / toplam):
    sum(rate(istio_requests_total{reporter="destination", response_code=~"5.."}[5m])) by (destination_service)
    /
    sum(rate(istio_requests_total{reporter="destination"}[5m])) by (destination_service)

Gecikme, 99. dilim (ms):
    histogram_quantile(0.99, sum(rate(istio_request_duration_milliseconds_bucket{reporter="destination"}[5m])) by (le, destination_service))

Ortalama (TUZAK: sorunu gizler) — karsilastirma icin:
    sum(rate(istio_request_duration_milliseconds_sum{reporter="destination"}[5m])) by (destination_service)
    /
    sum(rate(istio_request_duration_milliseconds_count{reporter="destination"}[5m])) by (destination_service)

Surum bazli hata orani (canary karari):
    sum(rate(istio_requests_total{reporter="destination", response_code=~"5.."}[5m])) by (destination_service, destination_version)
    /
    sum(rate(istio_requests_total{reporter="destination"}[5m])) by (destination_service, destination_version)

Doygunluk (pod CPU/bellek; cAdvisor via kubelet):
    sum(rate(container_cpu_usage_seconds_total{namespace="uretim", container!=""}[5m])) by (pod)
    sum(container_memory_working_set_bytes{namespace="uretim", container!=""}) by (pod)

`reporter="destination"`: ayni istegi kaynak ve hedef sidecar ikisi de sayar; birini secin.

## Log (Grafana > Explore > Loki, ya da http://localhost:3000)

Uretim'deki tum uygulama loglari (JSON alanlari cikar):
    {namespace="uretim", container=~"uygulama|frontend"} | json

Sadece hata seviyesi:
    {namespace="uretim", container=~"uygulama|frontend"} | json | seviye="error"

TEK BIR ISTEGIN iki servisteki yolculugu (istek_id'yi bir hata satirindan kopyalayin):
    {namespace="uretim", container=~"uygulama|frontend"} | json | istek_id="<istek-id>"

Izde gordugunuz yavas adimin logu (trace_id Jaeger'dan):
    {namespace="uretim", container=~"uygulama|frontend"} | json | trace_id="<trace-id>"

Sidecar access log'lari (Istio'nun urettigi, uygulama kodu yok):
    {namespace="uretim", container="istio-proxy"}
