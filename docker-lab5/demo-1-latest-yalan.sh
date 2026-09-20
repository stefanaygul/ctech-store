#!/usr/bin/env bash
# 1) "latest" bir kimlik degil, hareketli bir isaret.
set -euo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1

b() { docker build -q --build-arg FEATURE="$1" --build-arg APP_VERSION="$2" \
        --build-arg GIT_COMMIT="$3" -t lab5-demo:latest . >/dev/null; }

echo "== Dun: v1 kodu, 'latest' olarak push edildi =="
b baseline 1.0.0 aaaa111
DUN=$(docker inspect -f '{{.Id}}' lab5-demo:latest)
echo "latest -> ${DUN:0:26}"

echo
echo "== Bugun: kod degisti, ayni etiketle tekrar build =="
b discount-v2 1.1.0 bbbb222
BUGUN=$(docker inspect -f '{{.Id}}' lab5-demo:latest)
echo "latest -> ${BUGUN:0:26}"

echo
echo "Etiket ayni: lab5-demo:latest"
echo "Image ayni mi? -> $([ "$DUN" = "$BUGUN" ] && echo EVET || echo HAYIR)"
echo
echo "Uretimde 'hangi kod calisiyor?' sorusunun cevabi 'latest' ise, cevap yok demektir:"
docker run --rm --name lab5t -d -p 8085:8080 lab5-demo:latest >/dev/null
sleep 1
echo -n "  /version -> "; curl -s localhost:8085/version; echo
docker rm -f lab5t >/dev/null

echo
echo "Dunku image silinmedi ama artik ADSIZ (dangling) — geri donmek icin"
echo "elinizde sadece bu ID var, onu da hicbir yere yazmadiniz:"
docker images -f dangling=true --format '  {{.ID}}  {{.Repository}}:{{.Tag}}' | grep -F "${DUN:7:12}" || echo "  ${DUN:7:12}  <none>:<none>"
