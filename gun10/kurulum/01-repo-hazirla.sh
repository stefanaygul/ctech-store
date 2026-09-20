#!/bin/sh
# Gun 10 hazirlik 1/3: uygulama ve dagitim repolarina Gun 10 icerigini "uzerine yazarak" ekler.
# (Merge degil: Gun 9 dersi sirasinda main'de ne olduysa olsun, sonuc ayni olur.)
#   k8s-demo:      uygulama/server.js (1.7.0, JSON log), frontend/, chart/ (0.3.0), .gitlab-ci.yml (adim-5)
#   gitops-config: chart/ (0.3.0), ortamlar/*/surum.yaml (iki etiket)
# Kullanim: ./01-repo-hazirla.sh [branch]   (varsayilan main; test icin "gun10")
set -eu
BR="${1:-main}"
KOK=$(cd "$(dirname "$0")/../.." && pwd)       # ctech-bootcamp
CALISMA="${CALISMA:-$KOK/calisma}"                 # k8s-demo ve gitops-config klonlarinin bulundugu dizin
G10="$KOK/gun10"
APP="$CALISMA/k8s-demo"
GIT="$CALISMA/gitops-config"
GC="git -c user.name=Egitmen -c user.email=egitmen@gitlab.local"

echo "== k8s-demo ($BR)"
cd "$APP"; git fetch -q origin; git checkout -q -B "$BR" "origin/$BR" 2>/dev/null || git checkout -q -B "$BR" origin/main
cp "$G10/uygulama-guncelleme/server.js" uygulama/server.js
cp "$G10/uygulama-guncelleme/package.json" "$G10/uygulama-guncelleme/package-lock.json" uygulama/   # 1.7.0, express 4.22.3 (tarama temiz)
mkdir -p frontend && cp "$G10/uygulama-guncelleme/frontend/server.js" "$G10/uygulama-guncelleme/frontend/package.json" "$G10/uygulama-guncelleme/frontend/package-lock.json" "$G10/uygulama-guncelleme/frontend/Dockerfile" frontend/
rm -rf chart/templates && cp -R "$G10/chart-guncelleme/templates" chart/templates
cp "$G10/chart-guncelleme/Chart.yaml" chart/Chart.yaml; cp "$G10/chart-guncelleme/values.yaml" chart/values.yaml
cp "$G10/pipeline-adim-5-gun10.yml" ci-adimlar/adim-5-gun10.yml; cp ci-adimlar/adim-5-gun10.yml .gitlab-ci.yml
if [ "$BR" != "main" ]; then
  # test branch'inde de pipeline calissin
  sed -i.bak "s|    - if: \$CI_COMMIT_BRANCH == \$CI_DEFAULT_BRANCH|    - if: \$CI_COMMIT_BRANCH == \$CI_DEFAULT_BRANCH\n    - if: \$CI_COMMIT_BRANCH == \"$BR\"|; s|  GITOPS_BRANCH: \"main\"|  GITOPS_BRANCH: \"$BR\"|" .gitlab-ci.yml; rm -f .gitlab-ci.yml.bak
fi
git add -A; $GC commit -qm "Gun 10: 1.7.0 yapilandirilmis log, frontend servisi, chart 0.3.0, pipeline adim-5" || true
git push -q -u origin "$BR"; git log --oneline -1

echo "== gitops-config ($BR)"
cd "$GIT"; git fetch -q origin; git checkout -q -B "$BR" "origin/$BR" 2>/dev/null || git checkout -q -B "$BR" origin/main
rm -rf chart/templates && cp -R "$G10/chart-guncelleme/templates" chart/templates
cp "$G10/chart-guncelleme/Chart.yaml" chart/Chart.yaml; cp "$G10/chart-guncelleme/values.yaml" chart/values.yaml
cp "$G10/ortamlar-guncelleme/test/surum.yaml" ortamlar/test/surum.yaml
cp "$G10/ortamlar-guncelleme/uretim/surum.yaml" ortamlar/uretim/surum.yaml
if [ "$BR" != "main" ]; then sed -i.bak "s/targetRevision: main/targetRevision: $BR/" uygulamalar/*.yaml; rm -f uygulamalar/*.bak; fi
git add -A; $GC commit -qm "Gun 10: chart 0.3.0 (frontend), surum dosyalarinda iki etiket" || true
git push -q -u origin "$BR"; git log --oneline -1
echo "tamam. Simdi k8s-demo pipeline'i (branch $BR) iki image'i build edip imzalar ve test/surum.yaml'i yazar."
