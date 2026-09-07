#!/usr/bin/env bash
#
# Gun 10 olay senaryosunu baslatir.
# Arizayi calisan api dagitimina ortam degiskeniyle enjekte eder.
#
# Kullanim:
#   ./senaryolar/olay-senaryosu/baslat.sh
#   ORAN=30 ./senaryolar/olay-senaryosu/baslat.sh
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
# Servis adi da Helm release adiyla onlenmis olabilir (ctech-api).
SERVIS="${SERVIS:-$(kubectl -n "${AD_ALANI}" get svc -l app.kubernetes.io/name -o name 2>/dev/null \
  | grep -E '/(.*-)?api$' | head -1 | cut -d/ -f2)}"
SERVIS="${SERVIS:-$(kubectl -n "${AD_ALANI}" get svc -o name 2>/dev/null \
  | grep -E '/(.*-)?api$' | head -1 | cut -d/ -f2)}"
SERVIS="${SERVIS:-api}"
ORAN="${ORAN:-20}"
TRAFIK="${TRAFIK:-1}"

echo "==> Olay senaryosu baslatiliyor"
echo "    namespace : ${AD_ALANI}"
echo "    dagitim   : ${DAGITIM}"
echo "    ariza     : redis komutlarinin %${ORAN} kadari zaman asimina dusecek"

if kubectl -n "${AD_ALANI}" get configmap "${AYAR}" >/dev/null 2>&1; then
  kubectl -n "${AD_ALANI}" patch configmap "${AYAR}" --type merge \
    -p "{\"data\":{\"CHAOS_REDIS_TIMEOUT_PCT\":\"${ORAN}\"}}"
  kubectl -n "${AD_ALANI}" rollout restart "deployment/${DAGITIM}"
else
  kubectl -n "${AD_ALANI}" set env "deployment/${DAGITIM}" "CHAOS_REDIS_TIMEOUT_PCT=${ORAN}"
fi

kubectl -n "${AD_ALANI}" rollout status "deployment/${DAGITIM}" --timeout=180s

if [[ "${TRAFIK}" == "1" ]]; then
  echo "==> Arka plan trafigi baslatiliyor (musteri istekleri)"
  kubectl -n "${AD_ALANI}" delete deployment olay-trafik --ignore-not-found >/dev/null
  kubectl -n "${AD_ALANI}" apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: olay-trafik
  namespace: ${AD_ALANI}
spec:
  replicas: 2
  selector:
    matchLabels:
      app: olay-trafik
  template:
    metadata:
      labels:
        app: olay-trafik
    spec:
      containers:
        - name: istemci
          image: curlimages/curl:8.10.1
          command: ["sh", "-c"]
          args:
            - "while true; do curl -s -o /dev/null http://${SERVIS}:3000/api/products; sleep 1; done"
          resources:
            requests:
              cpu: 5m
              memory: 16Mi
            limits:
              cpu: 50m
              memory: 32Mi
YAML
fi

echo
echo "==> Hazir. Katilimcilara destek kaydini verin:"
echo "    senaryolar/olay-senaryosu/OKUBENI.md"
echo
echo "Durdurmak icin: ./senaryolar/olay-senaryosu/durdur.sh"
