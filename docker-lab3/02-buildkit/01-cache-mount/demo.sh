#!/usr/bin/env bash
# Cache mount kazancını ölçer: requirements.txt'i değiştirip iki yöntemi karşılaştırır.
set -euo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1

echo "== 1) Isınma turu (ikisini de bir kez build et) =="
docker build -q -t lab3:pip-nocache -f Dockerfile.no-cache . >/dev/null
docker build -q -t lab3:pip-cache   -f Dockerfile.cache    . >/dev/null

echo
echo "== 2) requirements.txt'e yeni bir paket ekle → katman invalidate olsun =="
cp requirements.txt /tmp/lab3-req.bak
echo "python-dateutil==2.9.0.post0" >> requirements.txt

echo
echo "--- NO CACHE (paketler ağdan yeniden iniyor) ---"
time docker build -q -t lab3:pip-nocache -f Dockerfile.no-cache . >/dev/null

echo
echo "--- CACHE MOUNT (paketler diskten geliyor) ---"
time docker build -q -t lab3:pip-cache -f Dockerfile.cache . >/dev/null

mv /tmp/lab3-req.bak requirements.txt
echo
echo "Cache'i görmek/temizlemek için:  docker buildx du   |   docker builder prune --filter type=exec.cachemount"
