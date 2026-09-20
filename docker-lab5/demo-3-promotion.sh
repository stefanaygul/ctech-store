#!/usr/bin/env bash
# 3) Ortam adi etiketi olmaz. Ayni image ortamlar arasinda ILERLER.
set -euo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1
IMG=acme/order-service
docker rmi -f $(docker images -q "$IMG") >/dev/null 2>&1 || true

docker build -q --build-arg APP_VERSION=2.3.0 --build-arg GIT_COMMIT=9f3c1ab77e40 \
  -t $IMG:2.3.0-9f3c1ab77e40 . >/dev/null
BASE=$(docker inspect -f '{{.Id}}' $IMG:2.3.0-9f3c1ab77e40)

echo "== YANLIS: her ortam icin yeniden BUILD =="
docker build -q --build-arg APP_VERSION=2.3.0 --build-arg GIT_COMMIT=9f3c1ab77e40 \
  --build-arg BUILD_DATE="$(date -u +%FT%TZ)" --no-cache -t $IMG:prod . >/dev/null
PROD=$(docker inspect -f '{{.Id}}' $IMG:prod)
echo "  staging'de test edilen: ${BASE:7:19}"
echo "  prod'a giden:           ${PROD:7:19}"
echo "  Ayni mi? -> $([ "$BASE" = "$PROD" ] && echo EVET || echo "HAYIR  <-- test ettiginiz sey uretime gitmedi")"

echo
echo "== DOGRU: promotion — build bir kez, etiket eklenir =="
docker tag $IMG:2.3.0-9f3c1ab77e40 $IMG:staging-current
docker tag $IMG:2.3.0-9f3c1ab77e40 $IMG:prod-current
docker images --format '{{.Repository}}:{{.Tag}}  {{.ID}}' | grep '^acme/order-service' | sort
echo
echo "Ucunun de ID'si ayni: ayni artifact, sadece nerede oldugunu gosteren isaretler."
echo "Ortam bilgisi image'in ICINDE degil, deploy config'inde (5. gun: build promotion)."
