#!/bin/sh
# Gun 10 hazirlik 2/3 — TUM yigini kurar (son kontrol icin). Derste ayni adimlar demolarda tek tek yapilir.
#   Istio (demo profili) -> Prometheus + Kiali -> Loki + promtail -> Grafana -> Jaeger + Telemetry
# Image'lar node'larda hazirsa ~3 dk. Kullanim: ./02-yigin-kur.sh
set -eu
KOK=$(cd "$(dirname "$0")" && pwd)
ISTIO="$KOK/istio-1.31.0"; export PATH="$ISTIO/bin:$PATH"
A="$ISTIO/samples/addons"

echo "== 1. Istio (demo profili)"
istioctl install --set profile=demo -y
kubectl wait --for=condition=ready pod --all -n istio-system --timeout=300s

echo "== 2. Prometheus + Kiali"
kubectl apply -f "$A/prometheus.yaml"
kubectl apply -f "$A/kiali.yaml"

echo "== 3. Loki + promtail (DaemonSet)"
kubectl apply -f "$A/loki.yaml"
helm upgrade --install promtail grafana/promtail --version 6.17.1 -n istio-system -f "$KOK/../izleme/promtail-degerler.yaml" >/dev/null

echo "== 4. Grafana"
kubectl apply -f "$A/grafana.yaml"

echo "== 5. Jaeger + iz ornekleme"
kubectl apply -f "$A/jaeger.yaml"
kubectl apply -f "$KOK/../izleme/telemetry-iz-ornekleme.yaml"

echo "== 6. Uyari kurallari (Prometheus ConfigMap'ine ek)"
"$KOK/uyari-kurali-yukle.sh"

echo "== bekleniyor"
kubectl wait --for=condition=ready pod --all -n istio-system --timeout=300s
kubectl -n istio-system get pods
echo "tamam. Arayuzler: istioctl dashboard kiali | prometheus | grafana | jaeger"
