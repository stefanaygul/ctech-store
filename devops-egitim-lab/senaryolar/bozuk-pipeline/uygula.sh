#!/usr/bin/env bash
#
# Bozuk pipeline vakasini calisma agacina uygular.
#
# Kullanim:
#   ./senaryolar/bozuk-pipeline/uygula.sh --vaka 1 --repo ~/ctech-store
#   ./senaryolar/bozuk-pipeline/uygula.sh --geri-al --repo ~/ctech-store
#
set -euo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAKA=""
REPO=""
GERI_AL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --vaka)    VAKA="${2:?vaka numarasi gerekli}"; shift 2 ;;
    --repo)    REPO="${2:?dizin gerekli}"; shift 2 ;;
    --geri-al) GERI_AL=1; shift ;;
    *) echo "Bilinmeyen parametre: $1" >&2; exit 1 ;;
  esac
done

[[ -n "${REPO}" ]] || { echo "--repo <dizin> gerekli" >&2; exit 1; }
[[ -d "${REPO}/api" ]] || { echo "Bu bir ctech-store deposu degil: ${REPO}" >&2; exit 1; }

if [[ "${GERI_AL}" -eq 1 ]]; then
  git -C "${REPO}" checkout -- .gitlab-ci.yml api/ 2>/dev/null || true
  echo "Geri alindi. Durum: git -C ${REPO} status"
  exit 0
fi

[[ "${VAKA}" =~ ^[1-4]$ ]] || { echo "--vaka 1..4 arasinda olmali" >&2; exit 1; }

KAYNAK="${BETIK_DIZIN}/vaka-${VAKA}/dosyalar"
[[ -d "${KAYNAK}" ]] || { echo "Vaka dosyalari bulunamadi: ${KAYNAK}" >&2; exit 1; }

if [[ -n "$(git -C "${REPO}" status --porcelain)" ]]; then
  echo "UYARI: calisma agacinda commit edilmemis degisiklik var." >&2
  echo "Once temizleyin: git -C ${REPO} status" >&2
  exit 1
fi

echo "Vaka ${VAKA} uygulaniyor -> ${REPO}"
while IFS= read -r dosya; do
  goreli="${dosya#"${KAYNAK}"/}"
  mkdir -p "${REPO}/$(dirname "${goreli}")"
  cp "${dosya}" "${REPO}/${goreli}"
  echo "  degistirildi: ${goreli}"
done < <(find "${KAYNAK}" -type f)

echo
echo "Beklenen log ornegi: senaryolar/bozuk-pipeline/vaka-${VAKA}/pipeline-log.txt"
echo
echo "Simdi degisikligi itin ve pipeline'i izleyin:"
echo "  cd ${REPO}"
echo "  git add -A && git commit -m 'vaka ${VAKA}' && git push"
echo
echo "Bitirince geri alin:"
echo "  ${BETIK_DIZIN}/uygula.sh --geri-al --repo ${REPO}"
