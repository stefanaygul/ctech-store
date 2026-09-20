#!/bin/sh
# Gun 10 hazirlik 3/3: Argo CD uygulamalari ayakta olsun (Gun 9 sonu durumu) ve uretim 1.7.0'i calistirsin.
# Sidecar enjeksiyonu YAPILMAZ — o Demo 1'de canli yapilir.
# Kullanim: ./04-uygulama-hazirla.sh [branch]
set -eu
BR="${1:-main}"
KOK=$(cd "$(dirname "$0")/../.." && pwd)       # ctech-bootcamp
CALISMA="${CALISMA:-$KOK/calisma}"                 # k8s-demo ve gitops-config klonlarinin bulundugu dizin
cd "$CALISMA/gitops-config"; git checkout -q "$BR"; git pull -q origin "$BR"
# push modelinden kalan helm release varsa kaldir (Argo yonetecek)
helm uninstall web -n test 2>/dev/null || true
kubectl apply -f uygulamalar/web-test.yaml -f uygulamalar/web-uretim.yaml
for a in web-test web-uretim; do kubectl -n argocd annotate application $a argocd.argoproj.io/refresh=normal --overwrite >/dev/null; done
sleep 8
kubectl -n argocd get applications
kubectl -n uretim get deploy,svc
echo "frontend'e erisim: kubectl -n uretim port-forward svc/frontend 8082:80 ; curl localhost:8082/siparis"
