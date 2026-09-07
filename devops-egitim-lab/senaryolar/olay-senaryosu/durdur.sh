#!/usr/bin/env bash
#
# Olay senaryosunu kaldirir ve ortami normale dondurur.
#
set -euo pipefail

# Egitmen baska bir cluster'a bakiyorsa: KUBECTL="kubectl --context X"
# shellcheck disable=SC2086
kubectl() { command ${KUBECTL:-kubectl} "$@"; }

AD_ALANI="${AD_ALANI:-ctech}"
# Gun 8'den sonra nesneler Helm release adiyla onlenir (ctech-api gibi).
# Sabit ad varsaymak yerine label ile buluyoruz.
DAGITIM="${DAGITIM:-$(kubectl -n "${AD_ALANI}" get deploy -l app=api \
  -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)}"
DAGITIM="${DAGITIM:-api}"
AYAR="${AYAR:-$(kubectl -n "${AD_ALANI}" get configmap -o name 2>/dev/null \
  | grep -E 'api-ayar$' | head -1 | cut -d/ -f2)}"
AYAR="${AYAR:-api-ayar}"

echo "==> Olay senaryosu kaldiriliyor"

kubectl -n "${AD_ALANI}" delete deployment olay-trafik --ignore-not-found

if kubectl -n "${AD_ALANI}" get configmap "${AYAR}" >/dev/null 2>&1; then
  kubectl -n "${AD_ALANI}" patch configmap "${AYAR}" --type merge \
    -p '{"data":{"CHAOS_REDIS_TIMEOUT_PCT":"0"}}'
  kubectl -n "${AD_ALANI}" rollout restart "deployment/${DAGITIM}"
else
  kubectl -n "${AD_ALANI}" set env "deployment/${DAGITIM}" CHAOS_REDIS_TIMEOUT_PCT-
fi

kubectl -n "${AD_ALANI}" rollout status "deployment/${DAGITIM}" --timeout=180s
echo "==> Ortam normale dondu."
