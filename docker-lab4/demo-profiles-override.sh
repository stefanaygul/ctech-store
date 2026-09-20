#!/usr/bin/env bash
# Profiles + override deseni — iki dakikalik demo.
set -uo pipefail
cd "$(dirname "$0")"

hr() { printf '\n=========== %s ===========\n' "$1"; }

# ayni dizindeki healthcheck demosu ayakta kalmis olabilir (ayni port)
docker compose -f docker-compose.fixed.yml down -v >/dev/null 2>&1
docker compose down -v >/dev/null 2>&1

hr "1) PROFILES — tanimli ama varsayilan olarak calismayan servisler"
echo ">>> varsayilan servisler (profilli olanlar burada bile GORUNMEZ):"
docker compose config --services | sed 's/^/    /'
echo
echo ">>> tanimli profiller:"
docker compose config --profiles | sed 's/^/    /'
echo
echo ">>> hepsi ('*' ile):"
docker compose --profile "*" config --services | sed 's/^/    /'
echo
echo ">>> 'docker compose up' NEYI baslatir? (profilsizler)"
docker compose up -d --wait 2>&1 | tail -4
docker compose ps --format 'table {{.Service}}\t{{.Status}}' | sed 's/^/    /'
echo "    -> seed ve adminer YOK. Tanimlilar ama profil istenmedi."

echo
echo ">>> test veri ureteci sadece profil adiyla calisir:"
docker compose --profile test run --rm seed 2>&1 | tail -6

hr "2) OVERRIDE — ayni base, iki ortam"
echo ">>> DEV  (base + override.yml, otomatik):"
docker compose config 2>/dev/null \
  | grep -E "^  [a-z]+:|published:|LOG_LEVEL:|replicas:|POSTGRES_PASSWORD" | sed 's/^/    /'

echo
echo ">>> PROD (base + prod.yml, acikca -f ile):"
docker compose -f docker-compose.yml -f docker-compose.prod.yml config 2>/dev/null \
  | grep -E "^  [a-z]+:|published:|LOG_LEVEL:|replicas:|POSTGRES_PASSWORD|memory:" | sed 's/^/    /'

echo
echo "    Fark: dev'de portlar disari acik + LOG_LEVEL=debug,"
echo "          prod'da port yok, parola secret dosyasindan, 3 replica + limit."
echo "    Ayni base dosyasi. Kopyala-yapistir yok."

hr "TEMIZLIK"
echo "docker compose down -v"
