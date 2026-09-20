#!/bin/sh
# Gun 10 hazirlik 1b/3: pipeline'in test'e yazdigi surumu uretime tasir (promosyon, dogrudan push).
# Derste bu adim MR ile yapilmisti (Gun 9 Demo 5); hazirlikta kisa yol.
# Kullanim: ./01b-uretime-tasi.sh [branch]
set -eu
BR="${1:-main}"
KOK=$(cd "$(dirname "$0")/../.." && pwd)       # ctech-bootcamp
CALISMA="${CALISMA:-$KOK/calisma}"                 # k8s-demo ve gitops-config klonlarinin bulundugu dizin
cd "$CALISMA/gitops-config"
git fetch -q origin; git checkout -q "$BR"; git pull -q origin "$BR"
sed '1s/.*/# Bu dosya yalnizca merge request ile degisir (test'"'"'ten promosyon)./' ortamlar/test/surum.yaml > ortamlar/uretim/surum.yaml
git add -A; git -c user.name=Egitmen -c user.email=egitmen@gitlab.local commit -qm "uretim: $(grep -m1 tag ortamlar/uretim/surum.yaml | cut -d'"' -f2) (Gun 10 hazirlik)" || true
git push -q origin "$BR"
echo "uretim surumu:"; cat ortamlar/uretim/surum.yaml
