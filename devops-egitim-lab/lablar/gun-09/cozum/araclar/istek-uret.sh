#!/usr/bin/env bash
#
# Surekli istek atarak rolling update sirasindaki kesintiyi olcer.
# Gun 9 Modul 1 icin. Ctrl-C ile durdurun; ozet basar.
#
# Kullanim:
#   ./araclar/istek-uret.sh                                  # http://localhost:30080/api/version
#   HEDEF=http://192.168.1.50:30080/api/version ./araclar/istek-uret.sh
#   ARALIK=0.1 ./araclar/istek-uret.sh
#
set -uo pipefail

HEDEF="${HEDEF:-http://localhost:30080/api/version}"
ARALIK="${ARALIK:-0.2}"
ZAMAN_ASIMI="${ZAMAN_ASIMI:-2}"

toplam=0
basarili=0
hatali=0
declare -a gorulen_surumler=()
baslangic=$(date +%s)

ozet() {
  bitis=$(date +%s)
  sure=$(( bitis - baslangic ))
  echo
  echo "----- ozet -----"
  echo "Hedef            : ${HEDEF}"
  echo "Sure             : ${sure} sn"
  echo "Toplam istek     : ${toplam}"
  echo "Basarili (2xx)   : ${basarili}"
  echo "Hatali           : ${hatali}"
  if (( toplam > 0 )); then
    awk -v h="${hatali}" -v t="${toplam}" 'BEGIN { printf "Hata orani       : %.2f %%\n", (h/t)*100 }'
    awk -v h="${hatali}" -v a="${ARALIK}" 'BEGIN { printf "Tahmini kesinti  : %.1f sn\n", h*a }'
  fi
  echo "Gorulen surumler : ${gorulen_surumler[*]:-yok}"
  exit 0
}
trap ozet INT TERM

echo "Istek uretiliyor: ${HEDEF} (her ${ARALIK} sn). Durdurmak icin Ctrl-C."
while true; do
  toplam=$(( toplam + 1 ))
  yanit="$(curl -s -m "${ZAMAN_ASIMI}" -w '\n%{http_code}' "${HEDEF}" 2>/dev/null)"
  kod="$(printf '%s' "${yanit}" | tail -1)"
  govde="$(printf '%s' "${yanit}" | sed '$d')"

  if [[ "${kod}" =~ ^2[0-9][0-9]$ ]]; then
    basarili=$(( basarili + 1 ))
    surum="$(printf '%s' "${govde}" | sed -n 's/.*"version":"\([^"]*\)".*/\1/p')"
    if [[ -n "${surum}" ]] && [[ ! " ${gorulen_surumler[*]:-} " == *" ${surum} "* ]]; then
      gorulen_surumler+=("${surum}")
      echo "  [$(date +%H:%M:%S)] yeni surum gorundu: ${surum}"
    fi
    printf '.'
  else
    hatali=$(( hatali + 1 ))
    printf 'X'
    echo " [$(date +%H:%M:%S)] HTTP ${kod:-baglanti-yok}"
  fi
  sleep "${ARALIK}"
done
