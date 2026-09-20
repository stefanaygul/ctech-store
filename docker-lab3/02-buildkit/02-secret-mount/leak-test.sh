#!/usr/bin/env bash
# ARG / COPY+rm / secret mount üçlüsünü yan yana koyar ve sızıntıyı KANITLAR.
set -uo pipefail
cd "$(dirname "$0")"
export DOCKER_BUILDKIT=1

TOKEN="ghp_SUPERSECRET_1234567890"
echo -n "$TOKEN" > token.txt

# docker save çıktısı OCI formatında: katmanlar blobs/sha256/* altında
# GZIP'Lİ TAR olarak durur. Düz `grep -r` bunların içini göremez ve yanlışlıkla
# "temiz" der. O yüzden her blob'u ayrıca açıp öyle arıyoruz.
scan_image() {
  local img="$1" dir list f hit
  dir="$(mktemp -d)"
  list="$(mktemp)"
  docker save "$img" | tar -x -C "$dir" 2>/dev/null

  find "$dir" -type f > "$list"
  while IFS= read -r f; do
    if tar -tzf "$f" >/dev/null 2>&1; then
      mkdir -p "$f.x" && tar -xzf "$f" -C "$f.x" 2>/dev/null
    elif tar -tf "$f" >/dev/null 2>&1; then
      mkdir -p "$f.x" && tar -xf "$f" -C "$f.x" 2>/dev/null
    fi
  done < "$list"

  hit="$(grep -rl "$TOKEN" "$dir" 2>/dev/null | head -1)"
  rm -rf "$dir" "$list"
  [ -n "$hit" ]
}

echo "=== Build: bad-arg / bad-copy / secret ==="
docker build -q --build-arg NPM_TOKEN="$TOKEN"      -t lab3:bad-arg  -f Dockerfile.bad-arg  . >/dev/null
docker build -q                                     -t lab3:bad-copy -f Dockerfile.bad-copy . >/dev/null
docker build -q --secret id=npm_token,src=token.txt -t lab3:secret   -f Dockerfile.secret   . >/dev/null

echo
echo "--- 1) ARG  ->  docker history ---"
# NOT: `docker history | grep -q` KULLANMA. grep -q ilk eslesmede cikar,
# docker SIGPIPE alir ve `set -o pipefail` yuzunden pipeline basarisiz sayilir
# -> sizinti VARKEN "temiz" dersin. Ciktiyi once degiskene al.
HIST_BAD="$(docker history --no-trunc lab3:bad-arg)"
if grep -q "$TOKEN" <<<"$HIST_BAD"; then
  echo "   SIZDI: token image gecmisinde duruyor."
  grep -o "$TOKEN" <<<"$HIST_BAD" | head -1 | sed 's/^/     kanit: /'
else
  echo "   (beklenmedik) history temiz"
fi

echo
echo "--- 2) COPY + rm  ->  katman icerigi ---"
if scan_image lab3:bad-copy; then
  echo "   SIZDI: token katmanda duruyor."
  echo "   'rm' sonraki katmanda whiteout yaratir, onceki katmani DEGISTIRMEZ."
else
  echo "   (beklenmedik) katmanlar temiz"
fi

echo
echo "--- 3) secret mount ---"
HIST_OK="$(docker history --no-trunc lab3:secret)"
grep -q "$TOKEN" <<<"$HIST_OK" \
  && echo "   (beklenmedik) history'de var" || echo "   history TEMIZ"
if scan_image lab3:secret; then
  echo "   (beklenmedik) katmanlarda var"
else
  echo "   katmanlar TEMIZ  <-- DOGRU YONTEM"
fi

rm -f token.txt
echo
echo "Not: bad-arg'i yeniden build edersen token build cache'ten gelir;"
echo "     tam temizlik icin 'docker builder prune' da gerekir."
