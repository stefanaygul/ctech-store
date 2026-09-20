#!/usr/bin/env bash
# 2) Etiketin uzerine yazilirsa geri donus yolu kaybolur.
# Lokal registry ile gercek digest'ler uzerinden gosterilir.
set -euo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1
REG=localhost:5555
IMG=$REG/order-service

docker rm -f lab5-registry >/dev/null 2>&1 || true
docker run -d --name lab5-registry -p 5555:5000 registry:2 >/dev/null
sleep 2

push() { # $1=feature $2=commit
  docker build -q --build-arg FEATURE="$1" --build-arg APP_VERSION=2.3.0 \
    --build-arg GIT_COMMIT="$2" -t $IMG:2.3.0 . >/dev/null
  docker push -q $IMG:2.3.0 >/dev/null
  docker inspect -f '{{index .RepoDigests 0}}' $IMG:2.3.0
}

echo "== 1 Ocak: v2.3.0 release edildi, uretime cikti =="
D1=$(push baseline aaaa111); echo "  $D1"
echo "  Bu digest'i not aldik: uretimde calisan sey bu."

echo
echo "== 15 Ocak: birisi hotfix yapip AYNI etiketle tekrar push etti =="
D2=$(push hotfix-typo bbbb222); echo "  $D2"

echo
echo "== 20 Ocak: uretimde sorun var, 'v2.3.0'a donelim =="
docker rmi -f $IMG:2.3.0 >/dev/null 2>&1 || true
docker pull -q $IMG:2.3.0 >/dev/null
docker run --rm --name lab5t -d -p 8086:8080 $IMG:2.3.0 >/dev/null; sleep 1
echo -n "  etiketle cektik   -> "; curl -s localhost:8086/version; echo
docker rm -f lab5t >/dev/null
echo "  Bekledigimiz: feature=baseline / commit=aaaa111"
echo "  Geldi:        feature=hotfix-typo  --> dondugumuz yer artik orasi degil."

echo
echo "== Kacis kapisi: digest ile pinleme =="
docker pull -q "${D1}" >/dev/null
docker run --rm --name lab5t -d -p 8087:8080 "${D1}" >/dev/null; sleep 1
echo -n "  digest ile cektik -> "; curl -s localhost:8087/version; echo
docker rm -f lab5t >/dev/null
echo
echo "Ders: etiket degisebilir, digest degisemez."
echo "Cozum digest'e mecbur kalmak degil; etiketi registry seviyesinde kilitlemek"
echo "(ECR immutable tags / GHCR immutable / Harbor tag immutability rule) ve"
echo "etikete zaten commit sha'sini yazip tekrar kullanilamaz hale getirmek."
echo
echo "Temizlik: docker rm -f lab5-registry"
