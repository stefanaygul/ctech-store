#!/usr/bin/env bash
#
# Gun 2 Modul 3 demosu: ENTRYPOINT/CMD bicimleri ve PID 1 sinyal problemi.
#
# Amac: "docker stop neden 10 saniye suruyor" sorusunun cevabini gostermek.
#
# Kullanim: ./04-pid1-sinyal.sh [--hizli]
#
set -euo pipefail

CALISMA="${CALISMA:-/tmp/pid1-demo}"
HIZLI=0
[[ "${1:-}" == "--hizli" ]] && HIZLI=1

mavi='\033[0;36m'; yesil='\033[0;32m'; kirmizi='\033[0;31m'; yok='\033[0m'
baslik() { printf "\n${mavi}=== %s ===${yok}\n" "$*"; }
ok()     { printf "${yesil}%s${yok}\n" "$*"; }
dikkat() { printf "${kirmizi}%s${yok}\n" "$*"; }
duraklat() { [[ "${HIZLI}" -eq 1 ]] && return 0; printf "\n(devam icin Enter) "; read -r _; }

command -v docker >/dev/null || { echo "docker gerekli" >&2; exit 1; }

temizle() {
  docker rm -f pid1-shell pid1-exec >/dev/null 2>&1 || true
  docker rmi -f pid1demo:shell pid1demo:exec >/dev/null 2>&1 || true
  rm -rf "${CALISMA}"
}
trap temizle EXIT

olcum() {
  local ad="$1" etiket="$2"
  docker rm -f "${ad}" >/dev/null 2>&1 || true
  docker run -d --name "${ad}" "${etiket}" >/dev/null
  sleep 2
  echo "  container icindeki surecler:"
  docker exec "${ad}" ps -o pid,args 2>/dev/null | sed 's/^/    /' | head -4
  local basla bitis
  basla=$(date +%s)
  docker stop "${ad}" >/dev/null
  bitis=$(date +%s)
  echo "  docker stop suresi : $(( bitis - basla )) saniye"
  echo "  cikis kodu         : $(docker inspect -f '{{.State.ExitCode}}' "${ad}")"
  echo "  uygulama loglari:"
  docker logs "${ad}" 2>&1 | sed 's/^/    /'
  docker rm -f "${ad}" >/dev/null
}

# ---------------------------------------------------------------------------
baslik "0. Test uygulamasi"
rm -rf "${CALISMA}"; mkdir -p "${CALISMA}"
cat > "${CALISMA}/uygulama.sh" <<'EOF'
#!/bin/sh
trap 'echo "[uygulama] SIGTERM alindi, temiz kapaniyorum"; exit 0' TERM
echo "[uygulama] basladi, PID=$$"
while true; do sleep 1; done
EOF
chmod +x "${CALISMA}/uygulama.sh"
cat "${CALISMA}/uygulama.sh" | sed 's/^/  /'
echo
echo "  Uygulama SIGTERM'i yakaliyor ve temiz kapaniyor. Sorun uygulamada degil."
duraklat

# ---------------------------------------------------------------------------
baslik "1. Shell form: CMD /uygulama.sh && echo bitti"
cat > "${CALISMA}/Dockerfile.shell" <<'EOF'
FROM alpine:3.20
COPY uygulama.sh /uygulama.sh
CMD /uygulama.sh && echo "bitti"
EOF
docker build -q -f "${CALISMA}/Dockerfile.shell" -t pid1demo:shell "${CALISMA}" >/dev/null
olcum pid1-shell pid1demo:shell
echo
dikkat "  PID 1 = /bin/sh. Uygulama PID 7. SIGTERM sh'a gitti, sh iletmedi."
dikkat "  Docker 10 saniye bekledi, sonra SIGKILL gonderdi. 137 = 128 + 9."
echo "  Log'da 'temiz kapaniyorum' satiri YOK."
duraklat

# ---------------------------------------------------------------------------
baslik "2. Exec form: CMD [\"/uygulama.sh\"]"
cat > "${CALISMA}/Dockerfile.exec" <<'EOF'
FROM alpine:3.20
COPY uygulama.sh /uygulama.sh
CMD ["/uygulama.sh"]
EOF
docker build -q -f "${CALISMA}/Dockerfile.exec" -t pid1demo:exec "${CALISMA}" >/dev/null
olcum pid1-exec pid1demo:exec
echo
ok "  PID 1 = uygulamanin kendisi. SIGTERM dogrudan ona gitti."
ok "  Bir saniyede temiz kapandi, cikis kodu 0."
duraklat

# ---------------------------------------------------------------------------
baslik "3. Ayni sorun sarmalayicilarda da var"
cat <<'EOF'
  Shell form olmasa bile araya bir surec girerse ayni sorun olusur:

    CMD ["npm", "start"]        -> PID 1 = npm, node onun cocugu
    CMD ["sh", "-c", "..."]     -> PID 1 = sh
    ENTRYPOINT ["./giris.sh"]   -> betik exec kullanmiyorsa PID 1 = betik

  Olculen deger (ayni uygulama, node:20-alpine):

    CMD ["npm", "start"]          -> docker stop 10.1 sn, cikis kodu 137
    CMD ["node", "src/index.js"]  -> docker stop 0.1 sn,  cikis kodu 0

  Uc cozum:
    1. Uygulamayi dogrudan exec form ile calistirin (tercih edilen)
    2. Sarmalayici betikte son satiri "exec <komut>" yapin
    3. Gercekten sarmalayici gerekiyorsa tini gibi bir init kullanin
       (docker run --init)
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "4. Bu neden Kubernetes'te daha da onemli"
cat <<'EOF'
  Kubernetes bir pod'u kaldirirken:

    1. Pod'u Service endpoint listesinden cikarir
    2. Container'a SIGTERM gonderir
    3. terminationGracePeriodSeconds (varsayilan 30 sn) bekler
    4. Hala ayaktaysa SIGKILL gonderir

  Uygulamaniz SIGTERM'i almiyorsa her pod kapanisi 30 saniye surer ve
  o sure boyunca yarim kalmis istekler hata dondurur.

  Gun 9'da rolling update sirasinda kesinti olcecegiz. Bu modulde
  ogrendiginiz sey o olcumun temelidir.
EOF

echo
ok "Demo bitti."
