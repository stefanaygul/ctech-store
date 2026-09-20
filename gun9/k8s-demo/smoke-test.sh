#!/bin/sh
# Smoke test: tam test takimi degil, "yeni surum ayakta ve cevap veriyor mu" sorusuna hizli cevap.
# Kullanim: ./smoke-test.sh http://adres[:port] [beklenen-surum]
# Basarisizlikta cikis kodu 1 -> pipeline'daki after_script geri alir.
#
# Neden surum kontrolu? Rollout bittikten sonra eski pod'lar birkac saniye daha trafik
# alabilir (preStop, kube-proxy gecikmesi). Sadece /health'e bakan bir test eski pod'un
# saglikli cevabini gorup "gecti" diyebilir. Once yeni surumun trafik aldigini dogruluyoruz.
set -e
ADRES="$1"; BEKLENEN="$2"
[ -n "$ADRES" ] || { echo "kullanim: $0 <adres> [beklenen-surum]"; exit 2; }
echo "smoke test: $ADRES  (beklenen surum: ${BEKLENEN:-kontrol edilmiyor})"

# 1) Yeni surum trafik aliyor mu? (en fazla 20 deneme x 2 sn)
if [ -n "$BEKLENEN" ]; then
  i=1
  while :; do
    GELEN=$(curl -sS -m 5 "$ADRES/" 2>/dev/null | sed -n 's/.*"surum":"\([^"]*\)".*/\1/p')
    [ "$GELEN" = "$BEKLENEN" ] && { echo "  yeni surum trafik aliyor: $GELEN"; break; }
    [ $i -ge 20 ] && { echo "  BASARISIZ: 40 sn icinde yeni surum gorulmedi (son gelen: '$GELEN')"; exit 1; }
    echo "  henuz eski surum cevap veriyor ($GELEN), bekleniyor ($i/20)"
    i=$((i+1)); sleep 2
  done
fi

# 2) Kritik uc noktalar, arka arkaya 5 kez (tum kopyalara dusmesi icin).
#    -f: HTTP 4xx/5xx hata sayilir; -m: zaman asimi
n=1
while [ $n -le 5 ]; do
  curl -fsS -m 5 "$ADRES/health" -o /tmp/h.json || { echo "  /health BASARISIZ (deneme $n)"; exit 1; }
  curl -fsS -m 5 "$ADRES/ready"  -o /tmp/r.json || { echo "  /ready BASARISIZ (deneme $n)"; exit 1; }
  curl -fsS -m 5 "$ADRES/"       -o /tmp/k.json || { echo "  / BASARISIZ (deneme $n)"; exit 1; }
  echo "  tur $n: /health=$(cat /tmp/h.json) /ready=$(cat /tmp/r.json) /=$(sed -n 's/.*"pod":"\([^"]*\)".*/\1/p' /tmp/k.json)"
  n=$((n+1)); sleep 1
done
echo "smoke test gecti"
