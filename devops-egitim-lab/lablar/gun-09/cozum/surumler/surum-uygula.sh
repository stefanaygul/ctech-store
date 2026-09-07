#!/usr/bin/env bash
#
# Ornek uygulamanin baska bir surumunu calisma agacina uygular.
# Gun 9 Modul 1 (rolling update ve rollback) icin.
#
# Kullanim:
#   ./surumler/surum-uygula.sh v2         # calisan, gorsel olarak farkli surum
#   ./surumler/surum-uygula.sh v3-bozuk   # aciliste duran surum
#   ./surumler/surum-uygula.sh v1         # ilk surume geri don (git ile)
#
set -euo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_KOK="$(cd "${BETIK_DIZIN}/.." && pwd)"
SURUM="${1:-}"

if [[ -z "${SURUM}" ]]; then
  echo "Kullanim: $0 <v1|v2|v3-bozuk>" >&2
  exit 1
fi

if [[ "${SURUM}" == "v1" ]]; then
  echo "v1'e donuluyor: git ile api/src ve web geri alinacak."
  git -C "${REPO_KOK}" checkout -- api/src/surum.js api/src/index.js web/ 2>/dev/null || true
  echo "Tamam. Degisiklikleri gormek icin: git -C ${REPO_KOK} status"
  exit 0
fi

KAYNAK="${BETIK_DIZIN}/${SURUM}"
[[ -d "${KAYNAK}" ]] || { echo "Bilinmeyen surum: ${SURUM}" >&2; exit 1; }

echo "Uygulanan surum: ${SURUM}"
while IFS= read -r dosya; do
  goreli="${dosya#"${KAYNAK}"/}"
  hedef="${REPO_KOK}/${goreli}"
  mkdir -p "$(dirname "${hedef}")"
  cp "${dosya}" "${hedef}"
  echo "  guncellendi: ${goreli}"
done < <(find "${KAYNAK}" -type f)

echo
echo "Simdi degisikligi commit edip etiketleyin:"
echo "  git add -A && git commit -m \"surum: ${SURUM}\" && git tag ${SURUM}"
