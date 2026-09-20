#!/usr/bin/env bash
# Sıralı vs paralel stage sürelerini yan yana ölçer.
set -euo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1

echo "=== SIRALI (lint -> test -> build) ==="
time docker build --no-cache -q -t lab3:seq -f Dockerfile.sequential . >/dev/null

echo
echo "=== PARALEL (lint | test | build) ==="
time docker build --no-cache -q -t lab3:par -f Dockerfile.parallel . >/dev/null

echo
echo "Beklenen: sıralı ~15sn, paralel ~5sn."
echo "Kanıt için:  docker build --no-cache --progress=plain -f Dockerfile.parallel ."
echo "  -> üç 'başladı' satırı neredeyse aynı saniyede düşer."
