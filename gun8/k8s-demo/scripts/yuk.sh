#!/usr/bin/env bash
# Demo 10 — HPA icin CPU yuku (/hesapla)
set -eu
URL="${1:-http://localhost:8080/hesapla}"
echo "yuk: $URL"
while true; do
  curl -s -o /dev/null "$URL" || true
done
