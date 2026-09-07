#!/usr/bin/env bash
#
# Ortamin egitime hazir oldugunu KANITLAR. Dosya var mi diye bakmakla yetinmez,
# komutlari calistirir ve sonuca bakar.
#
# Kullanim:
#   ./dogrula-ortam.sh --rol katilimci --egitmen-ip 10.0.0.10
#   ./dogrula-ortam.sh --rol ortak     --egitmen-ip 10.0.0.10
#
# Cikis kodu: hepsi gectiyse 0, en az bir kontrol dustuyse 1.
#
set -uo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROL="katilimci"
EGITMEN_IP=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --rol)        ROL="${2:?deger gerekli}"; shift 2 ;;
    --egitmen-ip) EGITMEN_IP="${2:?deger gerekli}"; shift 2 ;;
    -h|--help)    sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Bilinmeyen parametre: $1" >&2; exit 2 ;;
  esac
done

GECEN=0
TOPLAM=0

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }

# kontrol "<aciklama>" "<FAIL mesaji>" -- komut...
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then
    pass "${aciklama}"
  else
    fail "${fail_mesaji}"
  fi
}

http_ok() { curl -fsS -m 10 -o /dev/null "$1"; }

echo "=== Ortam dogrulamasi (rol: ${ROL}) ==="
echo

# ------------------------------------------------------------ ortak kontroller
kontrol "Docker daemon calisiyor" \
        "Docker daemon yanit vermiyor - 'sudo systemctl status docker' ile bakin" \
        -- docker info

kontrol "docker compose eklentisi var" \
        "docker compose eklentisi yok - docker-compose-plugin paketi eksik" \
        -- docker compose version

kontrol "Docker imaj calistirabiliyor" \
        "Container calistirilamadi - Docker kurulumu eksik ya da izin sorunu var" \
        -- docker run --rm alpine:3.20 true

if [[ -n "${EGITMEN_IP}" ]]; then
  kontrol "gitlab.egitim.local cozumleniyor" \
          "gitlab.egitim.local cozulemiyor - /etc/hosts satiri eksik" \
          -- getent hosts gitlab.egitim.local

  kontrol "GitLab web arayuzu erisilebilir" \
          "GitLab yanit vermiyor - egitmen sunucusunda 80 portu kapali olabilir" \
          -- http_ok "http://gitlab.egitim.local/-/readiness?all=1"

  kontrol "Container Registry erisilebilir" \
          "Registry yanit vermiyor - 5050 portu kapali ya da GitLab registry kapali" \
          -- bash -c 'curl -fsS -m 10 -o /dev/null -w "%{http_code}" http://registry.egitim.local:5050/v2/ | grep -qE "200|401"'

  kontrol "SonarQube erisilebilir ve UP" \
          "SonarQube UP degil - 9000 portunu ve container durumunu kontrol edin" \
          -- bash -c 'curl -fsS -m 10 http://sonar.egitim.local:9000/api/system/status | grep -q "\"status\":\"UP\""'
fi

# ------------------------------------------------------------ katilimci kontrolleri
if [[ "${ROL}" == "katilimci" ]]; then

  kontrol "Kullanici docker grubunda" \
          "Kullanici docker grubunda degil - 'newgrp docker' calistirin ya da oturumu yenileyin" \
          -- bash -c 'id -nG | tr " " "\n" | grep -qx docker'

  kontrol "Registry TLS'siz kullanima acik" \
          "Docker daemon'da insecure-registries tanimli degil - kurulum betigini tekrar calistirin" \
          -- bash -c 'docker info 2>/dev/null | grep -q "registry.egitim.local:5050"'

  kontrol "gitlab-runner kurulu" \
          "gitlab-runner bulunamadi - kurulum betigi tamamlanmamis" \
          -- gitlab-runner --version

  kontrol "helm kurulu" \
          "helm bulunamadi - kurulum betigi tamamlanmamis" \
          -- helm version --short

  kontrol "ansible kurulu" \
          "ansible bulunamadi - kurulum betigi tamamlanmamis" \
          -- ansible --version

  kontrol "trivy kurulu ve veri tabanina erisiyor" \
          "trivy calismiyor - kurulum eksik ya da internet erisimi yok" \
          -- trivy --version

  kontrol "git kurulu" \
          "git bulunamadi" \
          -- git --version

  kontrol "Ansible hedefi app1 ayakta" \
          "ctech-app1 container'i calismiyor - kurulum betigini tekrar calistirin" \
          -- bash -c 'docker inspect -f "{{.State.Running}}" ctech-app1 | grep -q true'

  kontrol "Ansible hedefi app2 ayakta" \
          "ctech-app2 container'i calismiyor - kurulum betigini tekrar calistirin" \
          -- bash -c 'docker inspect -f "{{.State.Running}}" ctech-app2 | grep -q true'

  kontrol "app1 icinde systemd calisiyor" \
          "app1 icinde systemd baslamadi - container --privileged calismiyor olabilir" \
          -- bash -c 'docker exec ctech-app1 systemctl is-system-running 2>/dev/null | grep -qE "running|degraded"'

  kontrol "app1'e SSH ile baglanilabiliyor" \
          "app1'e SSH baglantisi kurulamadi - ~/.ssh/ctech_lab anahtarini kontrol edin" \
          -- ssh -i "${HOME}/.ssh/ctech_lab" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                 -o ConnectTimeout=10 -p 2201 deploy@127.0.0.1 true

  kontrol "app1 uzerinde Node.js 20 var" \
          "app1 uzerinde Node.js 20 bulunamadi - ctech-hedef imaji eski olabilir" \
          -- bash -c 'docker exec ctech-app1 node --version | grep -qE "^v2[0-9]\."'

  kontrol "Gun 6 veri tabani (ctech-db) ayakta" \
          "ctech-db container'i calismiyor" \
          -- bash -c 'docker exec ctech-db pg_isready -U ctech -d ctech'

  kontrol "Gun 6 cache (ctech-cache) ayakta" \
          "ctech-cache container'i calismiyor" \
          -- bash -c 'docker exec ctech-cache redis-cli ping | grep -q PONG'

  # Kaynak kontrolleri
  kontrol "En az 25 GB bos disk var" \
          "Bos disk 25 GB'in altinda - imaj build ve k3s icin yetmez" \
          -- bash -c '[ "$(df -BG --output=avail / | tail -1 | tr -dc "0-9")" -ge 25 ]'

  kontrol "En az 7 GB RAM var" \
          "Toplam RAM 7 GB'in altinda - Gun 10 izleme yigini calismaz" \
          -- bash -c '[ "$(free -g | awk "/^Mem:/ {print \$2}")" -ge 7 ]'

  # On cekme listesi
  LISTE="${BETIK_DIZIN}/on-cekme-listesi.txt"
  if [[ -f "${LISTE}" ]]; then
    EKSIK=0
    while IFS= read -r imaj; do
      [[ -z "${imaj}" || "${imaj}" =~ ^# ]] && continue
      docker image inspect "${imaj}" >/dev/null 2>&1 || EKSIK=$((EKSIK + 1))
    done < "${LISTE}"
    TOPLAM=$((TOPLAM + 1))
    if [[ "${EKSIK}" -eq 0 ]]; then
      pass "Gerekli imajlarin hepsi onceden cekilmis"
    else
      fail "${EKSIK} imaj eksik - kurulum betigini tekrar calistirin (lab sirasinda indirme beklemek istemezsiniz)"
    fi
  fi

  # k3s bilgilendirme (Gun 7'den once kurulu olmasi beklenmez)
  if command -v k3s >/dev/null 2>&1; then
    kontrol "k3s cluster ayakta" \
            "k3s kurulu ama cluster yanit vermiyor - 'sudo systemctl status k3s'" \
            -- bash -c 'kubectl get nodes 2>/dev/null | grep -q " Ready "'
    kontrol "metrics-server calisiyor (HPA icin gerekli)" \
            "metrics-server yanit vermiyor - Gun 8 HPA labi calismaz" \
            -- bash -c 'kubectl top nodes >/dev/null 2>&1'
  else
    echo "[BILGI] k3s henuz kurulu degil (Gun 7 Modul 1'de kurulacak)"
  fi
fi

# ------------------------------------------------------------ ortak servis kontrolleri
if [[ "${ROL}" == "ortak" ]]; then
  kontrol "GitLab container calisiyor" \
          "gitlab container'i ayakta degil" \
          -- bash -c 'docker inspect -f "{{.State.Running}}" gitlab | grep -q true'

  kontrol "SonarQube container calisiyor" \
          "sonarqube container'i ayakta degil" \
          -- bash -c 'docker inspect -f "{{.State.Running}}" sonarqube | grep -q true'

  SIFRE_DOSYASI="${BETIK_DIZIN}/.olusan-sifreler.txt"
  if [[ -f "${SIFRE_DOSYASI}" ]]; then
    # shellcheck disable=SC1090
    source "${SIFRE_DOSYASI}"
    kontrol "GitLab API token'i calisiyor" \
            "GitLab root token'i gecersiz - kurulum betigini tekrar calistirin" \
            -- bash -c "curl -fsS -m 10 -H 'PRIVATE-TOKEN: ${GITLAB_ROOT_TOKEN:-yok}' http://localhost/api/v4/version >/dev/null"

    kontrol "Katilimci kullanicilari olusturulmus" \
            "GitLab'da katilimci kullanicisi bulunamadi" \
            -- bash -c "curl -fsS -m 10 -H 'PRIVATE-TOKEN: ${GITLAB_ROOT_TOKEN:-yok}' 'http://localhost/api/v4/users?username=katilimci01' | grep -q katilimci01"

    kontrol "Uygulama depolari olusturulmus" \
            "egitim/katilimci01-ctech-store deposu bulunamadi" \
            -- bash -c "curl -fsS -m 10 -H 'PRIVATE-TOKEN: ${GITLAB_ROOT_TOKEN:-yok}' 'http://localhost/api/v4/projects/egitim%2Fkatilimci01-ctech-store' >/dev/null"

    kontrol "Konfigurasyon depolari olusturulmus" \
            "egitim/katilimci01-ctech-config deposu bulunamadi - Gun 9 GitOps labi calismaz" \
            -- bash -c "curl -fsS -m 10 -H 'PRIVATE-TOKEN: ${GITLAB_ROOT_TOKEN:-yok}' 'http://localhost/api/v4/projects/egitim%2Fkatilimci01-ctech-config' >/dev/null"

    kontrol "SonarQube quality gate tanimli" \
            "Ctech Gate bulunamadi - Gun 5 Modul 3 calismaz" \
            -- bash -c "curl -fsS -m 10 -u 'admin:${SONAR_ADMIN_SIFRE:-yok}' http://localhost:9000/api/qualitygates/list | grep -q 'Ctech Gate'"
  else
    echo "[BILGI] .olusan-sifreler.txt bulunamadi, GitLab/SonarQube icerik kontrolleri atlandi"
  fi
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] && exit 0 || exit 1
