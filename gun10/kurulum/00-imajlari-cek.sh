#!/bin/sh
# Gun 10 hazirlik 0/3: yigin image'larini her kind node'una ONCEDEN cektirir (crictl pull).
# Derste kurulumlar saniyeler icinde biter. Bir kez calistirmak yeter; tekrar calistirmak zararsiz.
# Not: "kind load docker-image" Docker Desktop'in containerd image store'unda cok-platformlu
# image'larda hata veriyor; bu yuzden node'lar dogrudan cekiyor.
set -eu
IMAJLAR="
docker.io/istio/pilot:1.31.0
docker.io/istio/proxyv2:1.31.0
docker.io/prom/prometheus:v3.10.0
ghcr.io/prometheus-operator/prometheus-config-reloader:v0.89.0
docker.io/grafana/grafana:12.0.1
docker.io/jaegertracing/jaeger:2.17.0
quay.io/kiali/kiali:v2.27
docker.io/grafana/loki:3.6.7
docker.io/kiwigrid/k8s-sidecar:2.5.0
docker.io/grafana/promtail:3.5.1
docker.io/curlimages/curl:8.10.1
docker.io/library/busybox:1.28
"
for node in $(kind get nodes --name egitim); do
  echo "== $node"
  for i in $IMAJLAR; do
    docker exec "$node" crictl pull "$i" >/dev/null 2>&1 && echo "   ok  $i" || echo "   HATA $i"
  done
done
echo "tamam"
