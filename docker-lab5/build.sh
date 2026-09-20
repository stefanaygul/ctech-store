#!/usr/bin/env bash
# DOGRU DESEN: surum + commit birlikte. latest yok, ortam adi yok.
set -euo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1

VERSION="${VERSION:-2.3.0}"
# Repo yoksa demo icin sahte sha; CI'da: $(git rev-parse --short=12 HEAD)
COMMIT="$(git rev-parse --short=12 HEAD 2>/dev/null || echo 9f3c1ab77e40)"
DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
REPO="${REPO:-acme/order-service}"

# Tek image, uc etiket:
#   :2.3.0-9f3c1ab77e40  -> DEGISMEZ, gercek kimlik. Deploy bunu kullanir.
#   :2.3.0               -> okunabilir takma ad (release'te bir kez yazilir)
#   :2.3                 -> minor stream (patch'lerde kayar, bilerek)
IMMUTABLE="${REPO}:${VERSION}-${COMMIT}"

docker build \
  --build-arg APP_VERSION="${VERSION}" \
  --build-arg GIT_COMMIT="${COMMIT}" \
  --build-arg BUILD_DATE="${DATE}" \
  -t "${IMMUTABLE}" \
  -t "${REPO}:${VERSION}" \
  -t "${REPO}:${VERSION%.*}" \
  .

echo
echo "Build edildi: ${IMMUTABLE}"
echo
echo "--- Etiketten okunabilenler ---"
docker inspect -f '{{range $k,$v := .Config.Labels}}{{$k}}={{$v}}
{{end}}' "${IMMUTABLE}" | grep opencontainers
echo "--- Binary'nin kendi beyani ---"
echo "docker run --rm -p 8080:8080 ${IMMUTABLE}  &&  curl -s localhost:8080/version"
echo
echo "Gercek kimlik (image ID / digest):"
docker inspect -f '{{.Id}}' "${IMMUTABLE}"
