#!/usr/bin/env bash
#
# Gun 2 dogrulama (modul tabanli).
#   ./dogrula.sh        # gunun tum modulleri
#   ./dogrula.sh 3      # sadece Modul 3
#
# Bu betik katilimcinin KENDI urettigi seyi kontrol eder.
# Cozum dosyasi kopyalanmis olsa bile bazi kontroller katilimcinin
# kendi olcumunu calisma kagidina yazmasini gerektirir.
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
MINI="${MINI:-${HOME}/mini}"
KAGIT="${KAGIT:-${HOME}/gun-02-calisma-kagidi.md}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
ETIKET="ctech-api:dogrulama-m"

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
bilgi() { printf '[BILGI] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}

# --------------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: container nedir ---"

  kontrol "Kendi kok dosya sisteminizi cikardiniz" \
          "${MINI}/rootfs dizini yok - Gorev 1 yapilmamis" \
          -- test -d "${MINI}/rootfs"

  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${MINI}/rootfs/etc/os-release" ]]; then
    DAGITIM="$(grep -m1 '^ID=' "${MINI}/rootfs/etc/os-release" | cut -d= -f2 | tr -d '"')"
    HOST_DAGITIM="$(grep -m1 '^ID=' /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"')"
    if [[ -n "${DAGITIM}" && "${DAGITIM}" != "${HOST_DAGITIM}" ]]; then
      pass "Kok dosya sistemi host'tan farkli bir dagitim (${DAGITIM} vs ${HOST_DAGITIM})"
    else
      fail "Kok dosya sistemi host ile ayni dagitim - farkli bir imaj secin (debian:12-slim)"
    fi
  else
    fail "${MINI}/rootfs/etc/os-release okunamadi - docker export adimi eksik"
  fi

  # Namespace izolasyonunu gercekten calistir
  TOPLAM=$((TOPLAM + 1))
  if command -v unshare >/dev/null 2>&1; then
    SUREC="$(unshare --pid --fork --mount-proc ps -eo pid= 2>/dev/null | wc -l | tr -d ' ')"
    HOST_SUREC="$(ps -eo pid= | wc -l | tr -d ' ')"
    if [[ "${SUREC}" -lt 5 && "${HOST_SUREC}" -gt "${SUREC}" ]]; then
      pass "PID namespace calisiyor (icerde ${SUREC}, host'ta ${HOST_SUREC} surec)"
    else
      fail "PID namespace beklendigi gibi calismadi (icerde ${SUREC}, host ${HOST_SUREC}) - root ile calistirin"
    fi
  else
    fail "unshare bulunamadi - util-linux paketi eksik"
  fi

  TOPLAM=$((TOPLAM + 1))
  if [[ "$(stat -fc %T /sys/fs/cgroup 2>/dev/null)" == "cgroup2fs" ]]; then
    pass "Makine cgroup v2 kullaniyor (demolar calisir)"
  else
    fail "cgroup v2 degil - Modul 1 kaynak siniri demosu calismaz"
  fi

  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${KAGIT}" ]] && grep -qiE 'g[oö]rev *4|mini container' "${KAGIT}"; then
    pass "Calisma kagidina gozlem yazilmis"
  else
    bilgi "Calisma kagidi (${KAGIT}) bulunamadi ya da bos"
    fail "Gozlemlerinizi calisma kagidina yazin - moduller/gun-02/calisma-kagidi.md"
  fi
fi

# --------------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: Docker CLI ---"

  kontrol "Docker calisiyor" "Docker daemon yanit vermiyor" -- docker info

  # Named volume kaliciligini gercekten kanitla
  TOPLAM=$((TOPLAM + 1))
  docker volume rm dogrulama-m2 >/dev/null 2>&1
  if docker volume create dogrulama-m2 >/dev/null 2>&1 \
     && docker run --rm -v dogrulama-m2:/v alpine:3.20 sh -c 'echo kalici > /v/t' >/dev/null 2>&1 \
     && [ "$(docker run --rm -v dogrulama-m2:/v alpine:3.20 cat /v/t 2>/dev/null)" = "kalici" ]; then
    pass "Named volume container'lar arasinda veriyi koruyor"
  else
    fail "Named volume testi basarisiz"
  fi
  docker volume rm dogrulama-m2 >/dev/null 2>&1

  # User-defined ag DNS'ini gercekten kanitla
  TOPLAM=$((TOPLAM + 1))
  docker rm -f m2a m2b >/dev/null 2>&1; docker network rm dogrulama-ag >/dev/null 2>&1
  if docker network create dogrulama-ag >/dev/null 2>&1 \
     && docker run -d --name m2a --network dogrulama-ag alpine:3.20 sleep 60 >/dev/null 2>&1 \
     && docker run --rm --network dogrulama-ag alpine:3.20 ping -c1 -W2 m2a >/dev/null 2>&1; then
    pass "User-defined agda isim cozumleme calisiyor"
  else
    fail "User-defined agda isim cozulemedi - Docker DNS sorunu"
  fi
  docker rm -f m2a >/dev/null 2>&1; docker network rm dogrulama-ag >/dev/null 2>&1

  kontrol "Demo container'lari temizlenmis" \
          "n1/n2/bozuk gibi demo container'lari duruyor - 'docker rm -f' ile temizleyin" \
          -- bash -c '! docker ps -a --format "{{.Names}}" | grep -qE "^(n1|n2|bozuk|onbellek)$"'
fi

# --------------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: Dockerfile yazimi ---"

  kontrol "api/Dockerfile yazilmis" \
          "api/Dockerfile yok" \
          -- test -f "${REPO}/api/Dockerfile"

  kontrol "Iskeletteki TODO satirlari kalmamis" \
          "Dockerfile icinde hala 'TODO:' var" \
          -- bash -c "! grep -q 'TODO:' '${REPO}/api/Dockerfile'"

  kontrol "npm ci kullanilmis" \
          "'npm ci' yok - npm install kilitli surumlere uymaz" \
          -- grep -q "npm ci" "${REPO}/api/Dockerfile"

  kontrol "Bagimlilik katmani kaynak kodundan once" \
          "COPY package satiri COPY src satirindan sonra - onbellek her build'de bozulur" \
          -- bash -c "
              p=\$(grep -n 'COPY package' '${REPO}/api/Dockerfile' | head -1 | cut -d: -f1)
              s=\$(grep -n 'COPY.*src' '${REPO}/api/Dockerfile' | head -1 | cut -d: -f1)
              [ -n \"\$p\" ] && [ -n \"\$s\" ] && [ \"\$p\" -lt \"\$s\" ]"

  TOPLAM=$((TOPLAM + 1))
  if docker build -q -t "${ETIKET}" "${REPO}/api" >/dev/null 2>&1; then
    pass "Imaj build edilebiliyor"
  else
    fail "docker build basarisiz - komutu elle calistirip hatayi okuyun"
  fi

  # Uygulama gercekten calisiyor mu
  TOPLAM=$((TOPLAM + 1))
  docker rm -f dogrulama-m3 >/dev/null 2>&1
  docker run -d --name dogrulama-m3 -p 3996:3000 "${ETIKET}" >/dev/null 2>&1
  HAZIR=0
  for _ in $(seq 1 20); do
    curl -fsS -m 2 -o /dev/null http://127.0.0.1:3996/health 2>/dev/null && { HAZIR=1; break; }
    sleep 1
  done
  [[ "${HAZIR}" -eq 1 ]] && pass "Container calisiyor ve /health 200 donuyor" \
                          || fail "Container /health yanitlamadi - 'docker logs dogrulama-m3'"

  # SINYAL TESTI: bu modulun asil kontrolu
  DURUM="$(docker inspect -f '{{.State.Status}}' dogrulama-m3 2>/dev/null)"
  TOPLAM=$((TOPLAM + 1))
  if [[ "${DURUM}" != "running" ]]; then
    fail "Container ayakta degil (durum: ${DURUM:-yok}) - once 'docker logs dogrulama-m3' ile hatayi okuyun"
  else
    PID1="$(docker exec dogrulama-m3 ps -o pid,args --no-headers 2>/dev/null | awk '$1==1 {$1=""; print substr($0,2)}')"
    if [[ "${PID1}" == node* ]]; then
      pass "PID 1 dogrudan uygulama (${PID1:0:30})"
    else
      fail "PID 1 uygulama degil: '${PID1:-okunamadi}' - CMD exec biciminde ve sarmalayicisiz olmali (Modul 3 kavram 1.4)"
    fi
  fi

  TOPLAM=$((TOPLAM + 1))
  if [[ "${DURUM}" != "running" ]]; then
    fail "Sinyal testi yapilamadi - container ayakta degil"
  else
    BASLA=$(date +%s)
    docker stop dogrulama-m3 >/dev/null 2>&1
    SURE=$(( $(date +%s) - BASLA ))
    KOD="$(docker inspect -f '{{.State.ExitCode}}' dogrulama-m3 2>/dev/null)"
    if [[ "${SURE}" -le 5 && "${KOD}" == "0" ]]; then
      pass "Container SIGTERM ile temiz kapaniyor (${SURE} sn, cikis kodu ${KOD})"
    else
      fail "Kapanma ${SURE} sn surdu, cikis kodu ${KOD} - SIGTERM uygulamaya ulasmiyor (Modul 3 kavram 1.4)"
    fi
  fi
  docker rm -f dogrulama-m3 >/dev/null 2>&1
fi

# --------------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: best practice ---"

  kontrol ".dockerignore yazilmis" \
          "api/.dockerignore yok - build baglami gereksiz buyuk" \
          -- test -f "${REPO}/api/.dockerignore"

  kontrol ".dockerignore bagimlilik dizinini disliyor" \
          ".dockerignore icinde node_modules satiri yok" \
          -- grep -q "node_modules" "${REPO}/api/.dockerignore"

  kontrol "Uretim disi bagimliliklar kurulmuyor" \
          "Dockerfile'da '--omit=dev' yok" \
          -- grep -q -- "--omit=dev" "${REPO}/api/Dockerfile"

  kontrol "HEALTHCHECK tanimli" \
          "Dockerfile'da HEALTHCHECK yok" \
          -- grep -q "^HEALTHCHECK" "${REPO}/api/Dockerfile"

  kontrol "OCI etiketleri eklenmis" \
          "org.opencontainers.image etiketi yok - imajin hangi commit'ten geldigi belli degil" \
          -- grep -q "org.opencontainers.image" "${REPO}/api/Dockerfile"

  TOPLAM=$((TOPLAM + 1))
  docker build -q -t "${ETIKET}" "${REPO}/api" >/dev/null 2>&1
  UID_DEGERI="$(docker run --rm --entrypoint sh "${ETIKET}" -c 'id -u' 2>/dev/null | tr -d '[:space:]')"
  if [[ -n "${UID_DEGERI}" && "${UID_DEGERI}" != "0" ]]; then
    pass "Imaj root olmayan kullanici ile calisiyor (uid ${UID_DEGERI})"
  else
    fail "Imaj hala root ile calisiyor - USER satiri eksik"
  fi

  # HEALTHCHECK gercekten calisiyor mu
  TOPLAM=$((TOPLAM + 1))
  docker rm -f dogrulama-m4 >/dev/null 2>&1
  docker run -d --name dogrulama-m4 "${ETIKET}" >/dev/null 2>&1
  SAGLIK="baslamadi"
  for _ in $(seq 1 30); do
    SAGLIK="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}yok{{end}}' dogrulama-m4 2>/dev/null)"
    [[ "${SAGLIK}" == "healthy" || "${SAGLIK}" == "unhealthy" || "${SAGLIK}" == "yok" ]] && break
    sleep 2
  done
  if [[ "${SAGLIK}" == "healthy" ]]; then
    pass "HEALTHCHECK calisiyor ve container healthy"
  elif [[ "${SAGLIK}" == "yok" ]]; then
    fail "Imajda HEALTHCHECK tanimli degil"
  else
    fail "Container durumu '${SAGLIK}' - HEALTHCHECK yanlis port ya da yol kullaniyor"
  fi
  docker rm -f dogrulama-m4 >/dev/null 2>&1

  TOPLAM=$((TOPLAM + 1))
  BOYUT="$(docker images "${ETIKET}" --format '{{.Size}}' 2>/dev/null | head -1)"
  KATMAN="$(docker history "${ETIKET}" --format '{{.CreatedBy}}' 2>/dev/null | wc -l | tr -d ' ')"
  if [[ -n "${BOYUT}" ]]; then
    bilgi "Imaj boyutu ${BOYUT}, katman sayisi ${KATMAN}"
    bilgi "Bu degerler olcum tablosuna yazilmali (Gun 3'te 300 MB altina inecek)"
    pass "Olcum yapilabiliyor"
  else
    fail "Imaj boyutu okunamadi"
  fi
fi

docker rmi "${ETIKET}" >/dev/null 2>&1
echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] && exit 0 || exit 1
