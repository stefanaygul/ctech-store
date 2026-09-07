#!/usr/bin/env bash
#
# Gun 2 Modul 1 demosu: cgroup ile kaynak siniri.
#
# Amac: Kubernetes'in "OOMKilled, exit code 137" dedigi seyin
# aslinda ne oldugunu gostermek.
#
# Kullanim: sudo ./03-cgroup-kaynak-siniri.sh [--hizli]
#
set -euo pipefail

CG="/sys/fs/cgroup/demo-kaynak"
LIMIT_MB="${LIMIT_MB:-20}"
ISTENEN_MB="${ISTENEN_MB:-100}"
HIZLI=0
[[ "${1:-}" == "--hizli" ]] && HIZLI=1

mavi='\033[0;36m'; yesil='\033[0;32m'; kirmizi='\033[0;31m'; yok='\033[0m'
baslik() { printf "\n${mavi}=== %s ===${yok}\n" "$*"; }
ok()     { printf "${yesil}%s${yok}\n" "$*"; }
dikkat() { printf "${kirmizi}%s${yok}\n" "$*"; }
duraklat() { [[ "${HIZLI}" -eq 1 ]] && return 0; printf "\n(devam icin Enter) "; read -r _; }

[[ "${EUID}" -eq 0 ]] || { echo "Bu demo root gerektirir: sudo $0" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 gerekli" >&2; exit 1; }

temizle() { rmdir "${CG}" 2>/dev/null || true; }
trap temizle EXIT

# ---------------------------------------------------------------------------
baslik "1. cgroup surumu"
SURUM="$(stat -fc %T /sys/fs/cgroup)"
echo "  /sys/fs/cgroup tipi : ${SURUM}"
if [[ "${SURUM}" != "cgroup2fs" ]]; then
  echo "  UYARI: bu makine cgroup v1 kullaniyor, komutlar farklidir." >&2
fi
echo "  mevcut denetleyiciler: $(cat /sys/fs/cgroup/cgroup.controllers)"
cat <<'EOF'

Denetleyiciler cekirdegin kaynak muhasebesi tuttugu alanlardir.
"memory" ve "cpu" bugun kullanacaklarimiz.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "2. Limit koymadan 100 MB ayirmak"
echo "\$ python3 -c 'a = bytearray(${ISTENEN_MB}*1024*1024)'"
if python3 -c "a = bytearray(${ISTENEN_MB}*1024*1024)" 2>/dev/null; then
  ok "  basarili - kimse engellemedi"
else
  echo "  basarisiz (makinede zaten bellek yok)"
fi
duraklat

# ---------------------------------------------------------------------------
baslik "3. ${LIMIT_MB} MB'lik bir cgroup olustur"
temizle
mkdir -p "${CG}"
echo "\$ mkdir ${CG}"
echo "  olusan dosyalar: $(ls "${CG}" | grep -c .) adet denetim dosyasi"
echo
echo "\$ echo ${LIMIT_MB}M > ${CG}/memory.max"
echo "${LIMIT_MB}M" > "${CG}/memory.max"
echo "\$ echo 0 > ${CG}/memory.swap.max      (takas kapali, aksi halde oldurmez)"
echo 0 > "${CG}/memory.swap.max" 2>/dev/null || echo "  (swap denetimi yok, atlandi)"
echo
echo "  memory.max      : $(cat "${CG}/memory.max") bayt"
echo "  memory.current  : $(cat "${CG}/memory.current") bayt (henuz surec yok)"
duraklat

# ---------------------------------------------------------------------------
baslik "4. Ayni isi cgroup icinde denemek"
echo "\$ echo \$BASHPID > ${CG}/cgroup.procs   (bu kabugu cgroup'a al)"
echo "\$ python3 -c 'a = bytearray(${ISTENEN_MB}*1024*1024)'"
echo
set +e
( echo $BASHPID > "${CG}/cgroup.procs"
  python3 -c "a = bytearray(${ISTENEN_MB}*1024*1024); print('  ayrildi')" )
CIKIS=$?
set -e
echo
dikkat "  cikis kodu: ${CIKIS}"
echo
echo "  cgroup olay sayaclari:"
grep -E '^(max|oom|oom_kill) ' "${CG}/memory.events" | sed 's/^/    /'
cat <<'EOF'

  max      : limite kac kez dayanildi
  oom      : bellek yetersizligi kac kez olustu
  oom_kill : cekirdek kac sureci oldurdu
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "5. 137 sayisi nereden geliyor"
cat <<'EOF'
  128 + sinyal numarasi = cikis kodu
  SIGKILL = 9
  128 + 9 = 137

Gun 7'de bir pod'un OOMKilled olmasini inceleyeceksiniz:

  kubectl get pod ... -o jsonpath='{...lastState.terminated.exitCode}'
  137

Gordugunuz sey tam olarak bu: cekirdek, cgroup limitini asan sureci
SIGKILL ile oldurdu. Uygulama kendi kendine cikmadi, bu yuzden
log'da bir hata mesaji YOKTUR. Teshis cikis kodundan yapilir.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "6. Docker ayni seyi yapiyor mu"
if command -v docker >/dev/null 2>&1; then
  echo "\$ docker run --rm -m ${LIMIT_MB}m alpine:3.20 sh -c 'cat /sys/fs/cgroup/memory.max'"
  DEGER="$(docker run --rm -m "${LIMIT_MB}m" alpine:3.20 sh -c 'cat /sys/fs/cgroup/memory.max' 2>/dev/null || echo "okunamadi")"
  echo "  container icinden okunan limit: ${DEGER} bayt"
  echo
  echo "\$ docker run --rm -m ${LIMIT_MB}m python:3-alpine python -c 'a=bytearray(${ISTENEN_MB}*1024*1024)'"
  set +e
  docker run --rm -m "${LIMIT_MB}m" python:3-alpine python -c "a=bytearray(${ISTENEN_MB}*1024*1024)" >/dev/null 2>&1
  DCIKIS=$?
  set -e
  dikkat "  cikis kodu: ${DCIKIS}"
  echo
  echo "  'docker run -m' bizim elle yaptigimiz seyin kisayolu."
else
  echo "  (docker yok, bu adim atlandi)"
fi

echo
ok "Demo bitti."
