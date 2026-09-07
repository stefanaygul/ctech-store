#!/usr/bin/env bash
#
# Cluster icinden api servisine CPU yuku bindirir. Gun 8 Modul 2 (HPA) icin.
# Her istemci ayri bir pod'dur; yuk seviyesi replica sayisi ile ayarlanir.
#
# Kullanim:
#   ./araclar/yuk-uret.sh              # 4 istemci baslatir
#   ISTEMCI=8 ./araclar/yuk-uret.sh    # 8 istemci
#   ./araclar/yuk-uret.sh --durdur     # yuku kaldirir
#
set -euo pipefail

# Egitmen baska bir cluster'a bakiyorsa: KUBECTL="kubectl --context X"
# shellcheck disable=SC2086
kubectl() { command ${KUBECTL:-kubectl} "$@"; }
AD_ALANI="${AD_ALANI:-ctech}"
ISTEMCI="${ISTEMCI:-4}"
YANMA_MS="${YANMA_MS:-200}"
AD="yuk-ureteci"

if [[ "${1:-}" == "--durdur" ]]; then
  kubectl -n "${AD_ALANI}" delete deployment "${AD}" --ignore-not-found
  echo "Yuk ureticisi durduruldu."
  exit 0
fi

echo "Yuk baslatiliyor: ${ISTEMCI} istemci pod'u, her istek ${YANMA_MS} ms CPU"
echo "On kosul: api ConfigMap'inde ENABLE_DEBUG_ENDPOINTS=true olmali."

kubectl -n "${AD_ALANI}" apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${AD}
  namespace: ${AD_ALANI}
  labels:
    app: ${AD}
spec:
  replicas: ${ISTEMCI}
  selector:
    matchLabels:
      app: ${AD}
  template:
    metadata:
      labels:
        app: ${AD}
    spec:
      containers:
        - name: istemci
          image: curlimages/curl:8.10.1
          command: ["sh", "-c"]
          args:
            - "while true; do curl -s -o /dev/null -m 30 -X POST 'http://api:3000/api/debug/burn?ms=${YANMA_MS}' || sleep 1; done"
          resources:
            requests:
              cpu: 10m
              memory: 16Mi
            limits:
              cpu: 200m
              memory: 64Mi
YAML

echo
echo "Izlemek icin ayri bir terminalde:"
echo "  watch -n 5 'kubectl -n ${AD_ALANI} get hpa api; kubectl -n ${AD_ALANI} get pods -l app=api'"
