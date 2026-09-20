#!/bin/sh
# Loki'ye LogQL sorgusu (Grafana yokken). On kosul: kubectl -n istio-system port-forward svc/loki 3100:3100
# Kullanim: loki-sorgu.sh '<logql>' [limit] [akis-basina-satir]
curl -s -G http://localhost:3100/loki/api/v1/query_range --data-urlencode "query=$1" --data-urlencode "limit=${2:-20}" --data-urlencode "start=$(( $(date +%s) - 900 ))000000000" | python3 -c "
import sys,json; d=json.load(sys.stdin)['data']['result']; n=sum(len(r['values']) for r in d); print('  toplam satir:', n)
for r in d[:5]:
    for t,l in r['values'][:${3:-3}]: print('  ', l[:240])"
