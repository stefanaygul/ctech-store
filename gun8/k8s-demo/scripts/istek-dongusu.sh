#!/usr/bin/env bash
# Demo 4/5 — kesinti gostermek icin surekli istek
# Kullanim: ./istek-dongusu.sh
set -eu
URL="${1:-http://localhost:8080/}"
echo "istek dongusu: $URL (Ctrl-C ile dur)"
while true; do
  kod=$(curl -s -o /tmp/k8s-demo-body -w "%{http_code}" --max-time 2 "$URL" || echo ERR)
  echo "$(date +%H:%M:%S) $kod $(head -c 80 /tmp/k8s-demo-body 2>/dev/null || true)"
  sleep 0.3
done
