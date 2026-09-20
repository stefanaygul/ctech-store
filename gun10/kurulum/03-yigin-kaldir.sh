#!/bin/sh
# Gun 10 yiginini kaldirir (son kontrol sonrasi ya da tekrar prova icin). Image'lar node'larda kalir.
set -u
KOK=$(cd "$(dirname "$0")" && pwd)
ISTIO="$KOK/istio-1.31.0"; export PATH="$ISTIO/bin:$PATH"; A="$ISTIO/samples/addons"
kubectl delete -f "$KOK/../izleme/yuk-uret.yaml" --ignore-not-found
kubectl delete -f "$KOK/../izleme/telemetry-iz-ornekleme.yaml" --ignore-not-found
helm uninstall promtail -n istio-system 2>/dev/null || true
for f in jaeger grafana loki kiali prometheus; do kubectl delete -f "$A/$f.yaml" --ignore-not-found; done
istioctl uninstall --purge -y
kubectl delete namespace istio-system --ignore-not-found
kubectl label namespace uretim istio-injection- 2>/dev/null || true
# sidecar'li pod'lar sidecar'siz olarak yeniden gelsin
kubectl -n uretim delete pod --all 2>/dev/null || true
echo "yigin kaldirildi"
