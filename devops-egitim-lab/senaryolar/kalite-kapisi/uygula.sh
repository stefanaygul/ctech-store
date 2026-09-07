#!/usr/bin/env bash
#
# Gun 5 Modul 3: quality gate'i kiran hazir degisikligi calisma agacina uygular.
# Kod tabanina yeni bir dosya ekler ve app.js'e baglar.
#
# Kullanim:
#   ./senaryolar/kalite-kapisi/uygula.sh --repo ~/ctech-store
#   ./senaryolar/kalite-kapisi/uygula.sh --repo ~/ctech-store --geri-al
#
set -euo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO=""
GERI_AL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)    REPO="${2:?dizin gerekli}"; shift 2 ;;
    --geri-al) GERI_AL=1; shift ;;
    *) echo "Bilinmeyen parametre: $1" >&2; exit 1 ;;
  esac
done

[[ -n "${REPO}" ]] || { echo "--repo <dizin> gerekli" >&2; exit 1; }
[[ -d "${REPO}/api/src/routes" ]] || { echo "Bu bir ctech-store deposu degil: ${REPO}" >&2; exit 1; }

if [[ "${GERI_AL}" -eq 1 ]]; then
  rm -f "${REPO}/api/src/routes/kampanya.js"
  git -C "${REPO}" checkout -- api/src/app.js 2>/dev/null || true
  echo "Geri alindi. Durum: git -C ${REPO} status"
  exit 0
fi

cp "${BETIK_DIZIN}/kampanya.js" "${REPO}/api/src/routes/kampanya.js"
echo "eklendi: api/src/routes/kampanya.js"

python3 - "${REPO}/api/src/app.js" <<'PY'
import sys, pathlib
p = pathlib.Path(sys.argv[1])
t = p.read_text()
if 'kampanya' in t:
    print("app.js zaten baglanmis, degistirilmedi")
    raise SystemExit(0)
t = t.replace(
    "const debugRoutes = require('./routes/debug');",
    "const debugRoutes = require('./routes/debug');\nconst kampanyaRoutes = require('./routes/kampanya');",
    1)
t = t.replace(
    "  app.use('/api/orders', orderRoutes);",
    "  app.use('/api/orders', orderRoutes);\n  app.use('/api/kampanya', kampanyaRoutes);",
    1)
p.write_text(t)
print("guncellendi: api/src/app.js")
PY

echo
echo "Simdi commit edip bir merge request acin:"
echo "  cd ${REPO}"
echo "  git checkout -b ozellik/kampanya"
echo "  git add -A && git commit -m 'kampanya uc noktasi eklendi'"
echo "  git push -u origin ozellik/kampanya"
