#!/usr/bin/env bash
# İki dakikalık demo: healthcheck'siz çöküş -> healthcheck'li başarı.
set -uo pipefail
cd "$(dirname "$0")"

hr() { printf '\n=========== %s ===========\n' "$1"; }

hr "1) SAGLIK KONTROLU YOK"
# -v: volume'u sil ki Postgres her seferinde initdb yapsin, yaris net gorunsun
docker compose -f docker-compose.broken.yml down -v >/dev/null 2>&1
docker compose -f docker-compose.broken.yml up --abort-on-container-exit 2>&1 | grep -E "api-1|Container" | tail -8

echo
echo ">>> api'nin cikis kodu:"
cid="$(docker compose -f docker-compose.broken.yml ps -aq api)"
[ -n "$cid" ] && docker inspect -f '    api exit code = {{.State.ExitCode}}' "$cid"
docker compose -f docker-compose.broken.yml down -v >/dev/null 2>&1

hr "2) HEALTHCHECK + condition: service_healthy"
docker compose -f docker-compose.fixed.yml down -v >/dev/null 2>&1
time docker compose -f docker-compose.fixed.yml up -d --wait 2>&1 | tail -6

echo
echo ">>> durum:"
docker compose -f docker-compose.fixed.yml ps --format 'table {{.Service}}\t{{.Status}}'
echo
echo ">>> api loglari:"
docker compose -f docker-compose.fixed.yml logs api --no-log-prefix 2>&1 | tail -3
echo
echo ">>> curl:"
curl -fsS http://localhost:18080/ || echo "curl basarisiz"

echo
echo "Temizlik: docker compose -f docker-compose.fixed.yml down -v"
