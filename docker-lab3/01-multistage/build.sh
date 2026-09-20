#!/usr/bin/env bash
# Üç variantı build edip boyutları yan yana koyar.
set -euo pipefail
cd "$(dirname "$0")/.."   # context: docker-lab3/
export DOCKER_BUILDKIT=1

build() { echo "--- $1 ---"; time docker build -q -t "lab3:$1" -f "01-multistage/Dockerfile.$2" . >/dev/null; }

build single      single
build multi       multi
build distroless  distroless

echo
docker images --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}' | grep -E 'REPOSITORY|lab3:(single|multi|distroless)'

echo
echo "Katman sayısı (docker history -q üst katman dışında <missing> verir, RootFS'e bak):"
for t in single multi distroless; do
  printf '%-12s layers=%s\n' "$t" "$(docker inspect -f '{{len .RootFS.Layers}}' "lab3:$t")"
done

echo
echo "Çalıştır:  docker run --rm -p 8080:8080 lab3:distroless  &&  curl localhost:8080"
echo "Shell dene: docker run --rm -it lab3:distroless sh   -> ÇALIŞMAZ (shell yok, bu iyi bir şey)"
