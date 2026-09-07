#!/usr/bin/env bash
#
# Katilimci makinesini egitime hazirlar.
# Idempotenttir: iki kez calistirildiginda mevcut kurulumu bozmaz.
#
# Kullanim:
#   sudo ./kurulum-katilimci.sh --egitmen-ip 10.0.0.10 --katilimci katilimci01
#   sudo ./kurulum-katilimci.sh --egitmen-ip 10.0.0.10 --katilimci katilimci01 --offline
#
set -euo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

EGITMEN_IP=""
KATILIMCI=""
LINUX_KULLANICI="${SUDO_USER:-${USER}}"
OFFLINE=0
HELM_SURUM="v3.16.4"
TRIVY_SURUM="0.58.1"

renk_bilgi='\033[0;36m'; renk_ok='\033[0;32m'; renk_uyari='\033[0;33m'; renk_hata='\033[0;31m'; renk_yok='\033[0m'
adim()  { printf "${renk_bilgi}==> %s${renk_yok}\n" "$*"; }
bilgi() { printf "    %s\n" "$*"; }
tamam() { printf "${renk_ok}    [OK] %s${renk_yok}\n" "$*"; }
uyari() { printf "${renk_uyari}    [UYARI] %s${renk_yok}\n" "$*"; }
hata()  { printf "${renk_hata}[HATA] %s${renk_yok}\n" "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --egitmen-ip) EGITMEN_IP="${2:?deger gerekli}"; shift 2 ;;
    --katilimci)  KATILIMCI="${2:?deger gerekli}"; shift 2 ;;
    --kullanici)  LINUX_KULLANICI="${2:?deger gerekli}"; shift 2 ;;
    --offline)    OFFLINE=1; shift ;;
    -h|--help)    sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) hata "Bilinmeyen parametre: $1" ;;
  esac
done

[[ "${EUID}" -eq 0 ]] || hata "Bu betik root ile calistirilmalidir: sudo $0 ..."
[[ -n "${EGITMEN_IP}" ]] || hata "--egitmen-ip gerekli"
[[ -n "${KATILIMCI}" ]] || hata "--katilimci gerekli (ornek: katilimci01)"
id "${LINUX_KULLANICI}" >/dev/null 2>&1 || hata "Linux kullanicisi bulunamadi: ${LINUX_KULLANICI}"

EV_DIZINI="$(getent passwd "${LINUX_KULLANICI}" | cut -d: -f6)"

adim "Katilimci makinesi kurulumu"
bilgi "Egitmen IP       : ${EGITMEN_IP}"
bilgi "Katilimci        : ${KATILIMCI}"
bilgi "Linux kullanicisi: ${LINUX_KULLANICI} (${EV_DIZINI})"
bilgi "Offline modu     : $([[ ${OFFLINE} -eq 1 ]] && echo evet || echo hayir)"

# ---------------------------------------------------------------- 1. paketler
adim "1/10 Temel paketler"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
  ca-certificates curl jq git make tar gzip openssh-client \
  python3 python3-pip python3-venv unzip >/dev/null
tamam "temel paketler kurulu"

# ---------------------------------------------------------------- 2. hosts
adim "2/10 Isim cozumleme"
HOSTS_SATIRI="${EGITMEN_IP}  gitlab.egitim.local registry.egitim.local sonar.egitim.local"
if grep -q "gitlab.egitim.local" /etc/hosts; then
  sed -i "s|^.*gitlab.egitim.local.*$|${HOSTS_SATIRI}|" /etc/hosts
else
  echo "${HOSTS_SATIRI}" >> /etc/hosts
fi
grep -q "app1" /etc/hosts || echo "127.0.0.1  app1 app2" >> /etc/hosts
tamam "/etc/hosts hazir"

# ---------------------------------------------------------------- 3. docker
adim "3/10 Docker Engine"
if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  tamam "Docker zaten kurulu: $(docker --version)"
else
  install -m 0755 -d /etc/apt/keyrings
  [[ -f /etc/apt/keyrings/docker.asc ]] || {
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
  }
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "${VERSION_CODENAME}") stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin >/dev/null
  systemctl enable --now docker
  tamam "Docker kuruldu: $(docker --version)"
fi

adim "4/10 Registry ayari (TLS'siz, yalnizca egitim agi icin)"
mkdir -p /etc/docker
if [[ -f /etc/docker/daemon.json ]] && grep -q "registry.egitim.local:5050" /etc/docker/daemon.json; then
  tamam "insecure-registries zaten tanimli"
else
  python3 - <<PY
import json, pathlib
p = pathlib.Path('/etc/docker/daemon.json')
d = {}
if p.exists() and p.read_text().strip():
    try:
        d = json.loads(p.read_text())
    except Exception:
        d = {}
liste = set(d.get('insecure-registries', []))
liste.add('registry.egitim.local:5050')
d['insecure-registries'] = sorted(liste)
d.setdefault('log-driver', 'json-file')
d.setdefault('log-opts', {'max-size': '10m', 'max-file': '3'})
p.write_text(json.dumps(d, indent=2) + "\n")
PY
  systemctl restart docker
  tamam "insecure-registries eklendi ve docker yeniden baslatildi"
fi

usermod -aG docker "${LINUX_KULLANICI}"
tamam "${LINUX_KULLANICI} docker grubunda (yeni oturumda etkin olur)"

# ---------------------------------------------------------------- 5. gitlab runner
adim "5/10 GitLab Runner (kurulum; kayit Gun 4 Modul 2'da yapilacak)"
if command -v gitlab-runner >/dev/null 2>&1; then
  tamam "gitlab-runner zaten kurulu: $(gitlab-runner --version | head -1)"
else
  curl -fsSL "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.deb.sh" | bash >/dev/null
  apt-get install -y -qq gitlab-runner >/dev/null
  tamam "gitlab-runner kuruldu: $(gitlab-runner --version | head -1)"
fi

# ---------------------------------------------------------------- 6. kubectl + helm
adim "6/10 kubectl ve helm"
if command -v helm >/dev/null 2>&1; then
  tamam "helm zaten kurulu: $(helm version --short)"
else
  MIMARI="$(dpkg --print-architecture)"
  curl -fsSL "https://get.helm.sh/helm-${HELM_SURUM}-linux-${MIMARI}.tar.gz" -o /tmp/helm.tgz
  tar -xzf /tmp/helm.tgz -C /tmp
  install -m 0755 "/tmp/linux-${MIMARI}/helm" /usr/local/bin/helm
  rm -rf /tmp/helm.tgz "/tmp/linux-${MIMARI}"
  tamam "helm kuruldu: $(helm version --short)"
fi
bilgi "kubectl, k3s kurulumuyla birlikte gelecek (Gun 7 Modul 1)"

# ---------------------------------------------------------------- 7. ansible
adim "7/10 Ansible"
if command -v ansible >/dev/null 2>&1; then
  tamam "ansible zaten kurulu: $(ansible --version | head -1)"
else
  apt-get install -y -qq ansible >/dev/null
  tamam "ansible kuruldu: $(ansible --version | head -1)"
fi

# ---------------------------------------------------------------- 8. trivy
adim "8/10 Trivy"
if command -v trivy >/dev/null 2>&1; then
  tamam "trivy zaten kurulu: $(trivy --version | head -1)"
else
  MIMARI="$(dpkg --print-architecture)"
  case "${MIMARI}" in
    amd64) TRIVY_ARCH="Linux-64bit" ;;
    arm64) TRIVY_ARCH="Linux-ARM64" ;;
    *) hata "Desteklenmeyen mimari: ${MIMARI}" ;;
  esac
  curl -fsSL "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_SURUM}/trivy_${TRIVY_SURUM}_${TRIVY_ARCH}.tar.gz" -o /tmp/trivy.tgz
  tar -xzf /tmp/trivy.tgz -C /tmp trivy
  install -m 0755 /tmp/trivy /usr/local/bin/trivy
  rm -f /tmp/trivy.tgz /tmp/trivy
  tamam "trivy kuruldu: $(trivy --version | head -1)"
fi

# ---------------------------------------------------------------- 9. ansible hedefleri
adim "9/10 Ansible hedef sunuculari (systemd calistiran container'lar)"
ANAHTAR="${EV_DIZINI}/.ssh/ctech_lab"
if [[ ! -f "${ANAHTAR}" ]]; then
  sudo -u "${LINUX_KULLANICI}" mkdir -p "${EV_DIZINI}/.ssh"
  sudo -u "${LINUX_KULLANICI}" chmod 700 "${EV_DIZINI}/.ssh"
  sudo -u "${LINUX_KULLANICI}" ssh-keygen -t ed25519 -N "" -f "${ANAHTAR}" -C "ctech-lab" >/dev/null
  tamam "SSH anahtari uretildi: ${ANAHTAR}"
else
  tamam "SSH anahtari zaten var: ${ANAHTAR}"
fi

cp "${ANAHTAR}.pub" "${BETIK_DIZIN}/ansible-hedef/authorized_keys"
docker build -q -t ctech-hedef:1.0 "${BETIK_DIZIN}/ansible-hedef" >/dev/null
tamam "ctech-hedef:1.0 imaji hazir"

docker network inspect ctech-lab >/dev/null 2>&1 || docker network create ctech-lab >/dev/null
tamam "ctech-lab agi hazir"

hedef_baslat() {
  local ad="$1" port="$2"
  if docker inspect "${ad}" >/dev/null 2>&1; then
    docker start "${ad}" >/dev/null 2>&1 || true
    bilgi "${ad} zaten var, baslatildi"
    return
  fi
  docker run -d --name "${ad}" --hostname "${ad#ctech-}" --network ctech-lab \
    --privileged --cgroupns=host \
    -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run --tmpfs /run/lock \
    --restart unless-stopped \
    -p "${port}:22" ctech-hedef:1.0 >/dev/null
  bilgi "${ad} olusturuldu (SSH portu ${port})"
}
hedef_baslat ctech-app1 2201
hedef_baslat ctech-app2 2202

if ! docker inspect ctech-db >/dev/null 2>&1; then
  docker run -d --name ctech-db --hostname ctech-db --network ctech-lab \
    --restart unless-stopped \
    -e POSTGRES_DB=ctech -e POSTGRES_USER=ctech -e POSTGRES_PASSWORD=ctech \
    -v "${BETIK_DIZIN}/../uygulama/db/init.sql:/docker-entrypoint-initdb.d/init.sql:ro" \
    postgres:16-alpine >/dev/null
  bilgi "ctech-db olusturuldu"
else
  docker start ctech-db >/dev/null 2>&1 || true
fi

if ! docker inspect ctech-cache >/dev/null 2>&1; then
  docker run -d --name ctech-cache --hostname ctech-cache --network ctech-lab \
    --restart unless-stopped redis:7-alpine >/dev/null
  bilgi "ctech-cache olusturuldu"
else
  docker start ctech-cache >/dev/null 2>&1 || true
fi
tamam "Gun 6 hedefleri hazir: app1 (2201), app2 (2202), ctech-db, ctech-cache"

# ---------------------------------------------------------------- 10. imaj on cekme
adim "10/10 Imajlarin onceden cekilmesi"
LISTE="${BETIK_DIZIN}/on-cekme-listesi.txt"
if [[ -f "${LISTE}" ]]; then
  if [[ "${OFFLINE}" -eq 1 ]]; then
    uyari "Offline modu: imajlar cekilmiyor. Egitmen sunucusundan aynalanmis olmali."
  else
    while IFS= read -r imaj; do
      [[ -z "${imaj}" || "${imaj}" =~ ^# ]] && continue
      if docker image inspect "${imaj}" >/dev/null 2>&1; then
        bilgi "zaten var: ${imaj}"
      else
        bilgi "cekiliyor: ${imaj}"
        docker pull -q "${imaj}" >/dev/null || uyari "cekilemedi: ${imaj}"
      fi
    done < "${LISTE}"
    tamam "imaj on cekme bitti"
  fi
else
  uyari "on-cekme-listesi.txt bulunamadi, atlandi"
fi

# ---------------------------------------------------------------- ozet
echo
adim "Kurulum tamamlandi"
cat <<EOF

  GitLab       : http://gitlab.egitim.local        (kullanici: ${KATILIMCI})
  SonarQube    : http://sonar.egitim.local:9000
  Registry     : registry.egitim.local:5050
  SSH anahtari : ${ANAHTAR}
  Hedefler     : app1 -> localhost:2201, app2 -> localhost:2202

  ONEMLI: docker grubu uyeliginin etkin olmasi icin oturumu kapatip acin
  ya da su komutu calistirin:  newgrp docker

EOF

if [[ -x "${BETIK_DIZIN}/dogrula-ortam.sh" ]]; then
  adim "Ortam dogrulamasi"
  sudo -u "${LINUX_KULLANICI}" "${BETIK_DIZIN}/dogrula-ortam.sh" --rol katilimci --egitmen-ip "${EGITMEN_IP}" || \
    uyari "Dogrulama betigi hata dondurdu, ciktiya bakin"
fi
