#!/usr/bin/env bash
#
# Conventional Commits mesajlarina bakarak bir sonraki surum numarasini onerir
# ve changelog taslagi uretir.
#
# Kullanim:
#   ./araclar/surum-onerisi.sh              # son etiketten HEAD'e
#   ./araclar/surum-onerisi.sh v1.2.0       # verilen etiketten HEAD'e
#   ./araclar/surum-onerisi.sh --changelog  # changelog taslagini da bas
#
set -euo pipefail

CHANGELOG=0
BASLANGIC=""
for arg in "$@"; do
  case "${arg}" in
    --changelog) CHANGELOG=1 ;;
    -h|--help) sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) BASLANGIC="${arg}" ;;
  esac
done

git rev-parse --git-dir >/dev/null 2>&1 || { echo "Bu dizin bir git deposu degil." >&2; exit 1; }

if [[ -z "${BASLANGIC}" ]]; then
  BASLANGIC="$(git describe --tags --abbrev=0 2>/dev/null || echo "")"
fi

if [[ -z "${BASLANGIC}" ]]; then
  ARALIK="HEAD"
  MEVCUT="0.0.0"
  echo "Etiket bulunamadi; tum gecmis taraniyor."
else
  ARALIK="${BASLANGIC}..HEAD"
  MEVCUT="${BASLANGIC#v}"
fi

SAYI="$(git log "${ARALIK}" --oneline 2>/dev/null | wc -l | tr -d ' ')"
if [[ "${SAYI}" -eq 0 ]]; then
  echo "Son etiketten bu yana commit yok."
  exit 0
fi

KIRICI="$(git log "${ARALIK}" --pretty='%B' | grep -cE '^BREAKING CHANGE:|^[a-z]+(\([^)]*\))?!:' || true)"
OZELLIK="$(git log "${ARALIK}" --pretty='%s' | grep -cE '^feat(\([^)]*\))?!?:' || true)"
DUZELTME="$(git log "${ARALIK}" --pretty='%s' | grep -cE '^fix(\([^)]*\))?!?:' || true)"

IFS='.' read -r ANA ALT YAMA <<< "${MEVCUT}"
ANA="${ANA:-0}"; ALT="${ALT:-0}"; YAMA="${YAMA:-0}"

if [[ "${KIRICI}" -gt 0 ]]; then
  YENI="$((ANA + 1)).0.0"; GEREKCE="kirici degisiklik var"
elif [[ "${OZELLIK}" -gt 0 ]]; then
  YENI="${ANA}.$((ALT + 1)).0"; GEREKCE="yeni ozellik var"
elif [[ "${DUZELTME}" -gt 0 ]]; then
  YENI="${ANA}.${ALT}.$((YAMA + 1))"; GEREKCE="yalnizca duzeltme var"
else
  YENI="${ANA}.${ALT}.$((YAMA + 1))"; GEREKCE="feat/fix yok, yama artisi onerildi"
fi

cat <<EOF
Aralik        : ${ARALIK}
Commit sayisi : ${SAYI}
Kirici        : ${KIRICI}
Yeni ozellik  : ${OZELLIK}
Duzeltme      : ${DUZELTME}

Mevcut surum  : ${MEVCUT}
Onerilen      : ${YENI}   (${GEREKCE})

Etiketlemek icin:
  npm --prefix api version ${YENI} --no-git-tag-version
  git commit -am "chore(release): ${YENI}"
  git tag -a v${YENI} -m "surum ${YENI}"
  git push && git push --tags
EOF

if [[ "${CHANGELOG}" -eq 1 ]]; then
  echo
  echo "---------------- changelog taslagi ----------------"
  echo "## v${YENI} - $(date +%Y-%m-%d)"
  if [[ "${KIRICI}" -gt 0 ]]; then
    echo
    echo "### Kirici degisiklikler"
    git log "${ARALIK}" --pretty='%s%n%b' | grep -E '^BREAKING CHANGE:' | sed 's/^BREAKING CHANGE: */- /'
  fi
  if [[ "${OZELLIK}" -gt 0 ]]; then
    echo
    echo "### Yeni ozellikler"
    git log "${ARALIK}" --pretty='%s' | grep -E '^feat' \
      | sed -E 's/^feat(\(([^)]+)\))?!?: /- [\2] /' | sed 's/- \[\] /- /'
  fi
  if [[ "${DUZELTME}" -gt 0 ]]; then
    echo
    echo "### Duzeltmeler"
    git log "${ARALIK}" --pretty='%s' | grep -E '^fix' \
      | sed -E 's/^fix(\(([^)]+)\))?!?: /- [\2] /' | sed 's/- \[\] /- /'
  fi
fi
