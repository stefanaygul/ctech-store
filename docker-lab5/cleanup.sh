#!/usr/bin/env bash
set -uo pipefail
docker rm -f lab5-registry lab5t >/dev/null 2>&1
docker rmi -f lab5-demo:latest $(docker images -q 'acme/order-service') \
  $(docker images -q 'localhost:5555/order-service') >/dev/null 2>&1
echo "temizlendi"
