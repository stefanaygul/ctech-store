#!/bin/sh
# Dashboard JSON'unu Grafana'ya yukler (Istio addon Grafana: anonim admin, kimlik gerekmez).
# On kosul: kubectl -n istio-system port-forward svc/grafana 3000:3000  (ayri terminal)
set -eu
KOK=$(cd "$(dirname "$0")" && pwd)
python3 -c "import json; d=json.load(open('$KOK/dashboard-siparis-uretim.json')); d['id']=None; print(json.dumps({'dashboard': d, 'overwrite': True, 'folderId': 0}))" \
 | curl -s -X POST http://localhost:3000/api/dashboards/db -H 'Content-Type: application/json' -d @-
echo; echo "ac: http://localhost:3000/d/siparis-uretim"
