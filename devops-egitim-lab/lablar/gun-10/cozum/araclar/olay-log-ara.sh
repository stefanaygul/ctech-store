#!/usr/bin/env bash
#
# Bir correlation id'yi tum api pod'larinin loglarinda arar ve zaman sirasina dizer.
#
# Kullanim:
#   ./araclar/olay-log-ara.sh 8f3a1c22-...
#   ./araclar/olay-log-ara.sh --hatalar          # son 500 hatali istegi listeler
#
set -euo pipefail

AD_ALANI="${AD_ALANI:-ctech}"
ETIKET="${ETIKET:-app=api}"
SATIR="${SATIR:-2000}"

if [[ "${1:-}" == "--hatalar" ]]; then
  echo "Son ${SATIR} satirda 500 ile biten istekler:"
  kubectl -n "${AD_ALANI}" logs -l "${ETIKET}" --tail="${SATIR}" --prefix 2>/dev/null \
    | grep '"status":500' \
    | sed -n 's/.*"correlation_id":"\([^"]*\)".*"path":"\([^"]*\)".*/\1  \2/p' \
    | sort -u | head -20
  exit 0
fi

KIMLIK="${1:-}"
if [[ -z "${KIMLIK}" ]]; then
  echo "Kullanim: $0 <correlation-id>   ya da   $0 --hatalar" >&2
  exit 1
fi

echo "correlation_id = ${KIMLIK}"
echo "---------------------------------------------------------------"
kubectl -n "${AD_ALANI}" logs -l "${ETIKET}" --tail="${SATIR}" --prefix 2>/dev/null \
  | grep -- "${KIMLIK}" \
  | sed 's/^\[[^]]*\] //' \
  | sort
echo "---------------------------------------------------------------"
echo "Ipucu: component alanina bakin. Hangi bilesen once sikayet etti?"
