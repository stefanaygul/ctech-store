#!/usr/bin/env bash
# Multi-arch build akışı. Registry'ye push gerektiren adımlar yorumlu bırakıldı.
set -euo pipefail
cd "$(dirname "$0")/../.."   # context: docker-lab3/

echo "=== 0) Mevcut builder'lar ==="
docker buildx ls

echo
echo "=== 1) docker-container driver'lı builder (multi-arch için ŞART) ==="
# Varsayılan 'docker' driver tek mimari üretir. Manifest list için container driver:
docker buildx create --name lab3-builder --driver docker-container --use 2>/dev/null || docker buildx use lab3-builder
docker buildx inspect --bootstrap | head -20

echo
echo "=== 2) QEMU emülatörlerini kur (naive yöntem / farklı arch'ta RUN için) ==="
echo "docker run --privileged --rm tonistiigi/binfmt --install all"

echo
echo "=== 3) Tek komutla iki mimari (local test: --load tek platform ister) ==="
docker buildx build --platform linux/amd64 \
  -t lab3:multiarch-amd64 --load \
  -f 02-buildkit/04-multi-arch/Dockerfile.multiarch . 

echo
echo "=== 4) Gerçek multi-arch: manifest list SADECE registry'ye push ile oluşur ==="
cat <<'CMD'
docker buildx build \
  --platform linux/amd64,linux/arm64,linux/arm/v7 \
  -t <registry>/lab3:1.0.0 \
  --build-arg APP_VERSION=1.0.0 \
  --cache-to   type=registry,ref=<registry>/lab3:buildcache,mode=max \
  --cache-from type=registry,ref=<registry>/lab3:buildcache \
  --provenance=true --sbom=true \
  --push \
  -f 02-buildkit/04-multi-arch/Dockerfile.multiarch .

# Sonucu doğrula (tek tag, iki mimari):
docker buildx imagetools inspect <registry>/lab3:1.0.0
CMD

echo
echo "Not: Kurumda ARM (Graviton/Ampere) node varsa aynı tag hem x86 hem ARM node'da çalışır;"
echo "     kubelet kendi mimarisine uyan manifest'i çeker. Ayrı tag/pipeline gerekmez."
