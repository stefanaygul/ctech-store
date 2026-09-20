#!/bin/sh
# Istio addon Prometheus'una uyari kurallarini yukler.
# ConfigMap 'prometheus' zaten rule_files ile /etc/config/alerting_rules.yml'i okuyor (varsayilan icerik: {});
# o anahtara bizim kurallarimizi yaziyoruz. Yanindaki config-reloader ~1 dk icinde yeniden yukler (restart yok).
set -eu
KOK=$(cd "$(dirname "$0")" && pwd)
KURAL="$KOK/../izleme/prometheus-uyari-kurali.yaml"
python3 - "$KURAL" <<'PY'
import sys, subprocess, json
kural = open(sys.argv[1]).read()
patch = json.dumps({"data": {"alerting_rules.yml": kural}})
subprocess.run(["kubectl","-n","istio-system","patch","cm","prometheus","--type=merge","-p",patch], check=True)
PY
echo "uyari kurallari yazildi. Kontrol: Prometheus > Status > Rules (1 dk icinde), Alerts sekmesi"
