#!/usr/bin/env bash
#
# Egitmen sunucusunda ortak servisleri kurar: GitLab CE, Container Registry, SonarQube.
# Idempotenttir: iki kez calistirildiginda mevcut kurulumu bozmaz.
#
# Kullanim:
#   sudo ./kurulum-ortak.sh --katilimci-sayisi 12
#   sudo ./kurulum-ortak.sh --katilimci-sayisi 12 --veri-dizini /srv/egitim
#
set -euo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

KATILIMCI_SAYISI=12
VERI_DIZINI="/srv/egitim"
GITLAB_SURUM="17.5.1-ce.0"
SONARQUBE_SURUM="10.6-community"
EGITMEN_IP=""

SIFRE_DOSYASI="${BETIK_DIZIN}/.olusan-sifreler.txt"

renk_bilgi='\033[0;36m'; renk_ok='\033[0;32m'; renk_uyari='\033[0;33m'; renk_hata='\033[0;31m'; renk_yok='\033[0m'

adim()  { printf "${renk_bilgi}==> %s${renk_yok}\n" "$*"; }
bilgi() { printf "    %s\n" "$*"; }
tamam() { printf "${renk_ok}    [OK] %s${renk_yok}\n" "$*"; }
uyari() { printf "${renk_uyari}    [UYARI] %s${renk_yok}\n" "$*"; }
hata()  { printf "${renk_hata}[HATA] %s${renk_yok}\n" "$*" >&2; exit 1; }

kullanim() {
  sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --katilimci-sayisi) KATILIMCI_SAYISI="${2:?deger gerekli}"; shift 2 ;;
    --veri-dizini)      VERI_DIZINI="${2:?deger gerekli}"; shift 2 ;;
    --egitmen-ip)       EGITMEN_IP="${2:?deger gerekli}"; shift 2 ;;
    -h|--help)          kullanim ;;
    *) hata "Bilinmeyen parametre: $1" ;;
  esac
done

[[ "${EUID}" -eq 0 ]] || hata "Bu betik root ile calistirilmalidir: sudo $0 ..."
[[ "${KATILIMCI_SAYISI}" =~ ^[0-9]+$ ]] || hata "--katilimci-sayisi sayi olmali"

if [[ -z "${EGITMEN_IP}" ]]; then
  EGITMEN_IP="$(ip -4 -o addr show scope global | awk '{print $4}' | cut -d/ -f1 | head -1)"
fi
[[ -n "${EGITMEN_IP}" ]] || hata "Egitmen sunucusunun IP adresi bulunamadi, --egitmen-ip ile verin"

adim "Ortak servis kurulumu basliyor"
bilgi "Egitmen IP     : ${EGITMEN_IP}"
bilgi "Katilimci      : ${KATILIMCI_SAYISI}"
bilgi "Veri dizini    : ${VERI_DIZINI}"
bilgi "GitLab surumu  : ${GITLAB_SURUM}"

# ---------------------------------------------------------------- 1. paketler
adim "1/9 Temel paketler"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq ca-certificates curl jq openssl uuid-runtime >/dev/null
tamam "ca-certificates, curl, jq, openssl kurulu"

# ---------------------------------------------------------------- 2. docker
adim "2/9 Docker Engine"
if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  tamam "Docker zaten kurulu: $(docker --version)"
else
  install -m 0755 -d /etc/apt/keyrings
  if [[ ! -f /etc/apt/keyrings/docker.asc ]]; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
  fi
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "${VERSION_CODENAME}") stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin >/dev/null
  systemctl enable --now docker
  tamam "Docker kuruldu: $(docker --version)"
fi

# ---------------------------------------------------------------- 3. hosts
adim "3/9 Isim cozumleme (/etc/hosts)"
HOSTS_SATIRI="${EGITMEN_IP}  gitlab.egitim.local registry.egitim.local sonar.egitim.local"
if grep -q "gitlab.egitim.local" /etc/hosts; then
  sed -i "s|^.*gitlab.egitim.local.*$|${HOSTS_SATIRI}|" /etc/hosts
  tamam "/etc/hosts guncellendi"
else
  echo "${HOSTS_SATIRI}" >> /etc/hosts
  tamam "/etc/hosts satiri eklendi"
fi

# ---------------------------------------------------------------- 4. sysctl
adim "4/9 Cekirdek ayarlari (SonarQube icin)"
if [[ "$(sysctl -n vm.max_map_count)" -lt 524288 ]]; then
  sysctl -w vm.max_map_count=524288 >/dev/null
  grep -q "vm.max_map_count" /etc/sysctl.conf || echo "vm.max_map_count=524288" >> /etc/sysctl.conf
  tamam "vm.max_map_count=524288"
else
  tamam "vm.max_map_count zaten yeterli"
fi

# ---------------------------------------------------------------- 5. dizinler
adim "5/9 Veri dizinleri"
mkdir -p "${VERI_DIZINI}"/gitlab/{config,logs,data}
mkdir -p "${VERI_DIZINI}"/sonarqube/{data,extensions,logs}
mkdir -p "${VERI_DIZINI}"/sonar-db
chmod 700 "${VERI_DIZINI}"
tamam "${VERI_DIZINI} hazir"

# ---------------------------------------------------------------- 6. sifreler
adim "6/9 Sifreler"
uret_sifre() { openssl rand -base64 18 | tr -d '/+=' | head -c 20; }

if [[ -f "${SIFRE_DOSYASI}" ]]; then
  # shellcheck disable=SC1090
  source "${SIFRE_DOSYASI}"
  tamam "Mevcut sifre dosyasi kullaniliyor: ${SIFRE_DOSYASI}"
else
  GITLAB_ROOT_SIFRE="$(uret_sifre)"
  GITLAB_ROOT_TOKEN="glpat-$(openssl rand -hex 10)"
  SONAR_ADMIN_SIFRE="$(uret_sifre)"
  KATILIMCI_SIFRE="$(uret_sifre)"
  SONAR_DB_SIFRE="$(uret_sifre)"
  umask 077
  cat > "${SIFRE_DOSYASI}" <<EOF
# Egitim ortami sifreleri - egitim sonunda silin.
GITLAB_ROOT_SIFRE='${GITLAB_ROOT_SIFRE}'
GITLAB_ROOT_TOKEN='${GITLAB_ROOT_TOKEN}'
SONAR_ADMIN_SIFRE='${SONAR_ADMIN_SIFRE}'
SONAR_DB_SIFRE='${SONAR_DB_SIFRE}'
KATILIMCI_SIFRE='${KATILIMCI_SIFRE}'
EOF
  tamam "Sifreler uretildi: ${SIFRE_DOSYASI}"
fi

# ---------------------------------------------------------------- 7. compose
adim "7/9 Servisler ayaga kaldiriliyor"
cat > "${VERI_DIZINI}/docker-compose.yml" <<EOF
services:
  gitlab:
    image: gitlab/gitlab-ce:${GITLAB_SURUM}
    container_name: gitlab
    hostname: gitlab.egitim.local
    restart: unless-stopped
    shm_size: 256m
    environment:
      GITLAB_ROOT_PASSWORD: '${GITLAB_ROOT_SIFRE}'
      GITLAB_OMNIBUS_CONFIG: |
        external_url 'http://gitlab.egitim.local'
        registry_external_url 'http://registry.egitim.local:5050'
        registry_nginx['listen_port'] = 5050
        registry_nginx['listen_https'] = false
        gitlab_rails['gitlab_shell_ssh_port'] = 2222
        gitlab_rails['initial_root_password'] = '${GITLAB_ROOT_SIFRE}'
        gitlab_rails['gitlab_default_projects_features_container_registry'] = true
        prometheus_monitoring['enable'] = false
        alertmanager['enable'] = false
        grafana['enable'] = false
        puma['worker_processes'] = 2
        sidekiq['max_concurrency'] = 9
    ports:
      - "80:80"
      - "5050:5050"
      - "2222:22"
    volumes:
      - ${VERI_DIZINI}/gitlab/config:/etc/gitlab
      - ${VERI_DIZINI}/gitlab/logs:/var/log/gitlab
      - ${VERI_DIZINI}/gitlab/data:/var/opt/gitlab

  sonar-db:
    image: postgres:16-alpine
    container_name: sonar-db
    restart: unless-stopped
    environment:
      POSTGRES_DB: sonar
      POSTGRES_USER: sonar
      POSTGRES_PASSWORD: '${SONAR_DB_SIFRE}'
    volumes:
      - ${VERI_DIZINI}/sonar-db:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U sonar"]
      interval: 10s
      timeout: 5s
      retries: 10

  sonarqube:
    image: sonarqube:${SONARQUBE_SURUM}
    container_name: sonarqube
    restart: unless-stopped
    depends_on:
      sonar-db:
        condition: service_healthy
    environment:
      SONAR_JDBC_URL: jdbc:postgresql://sonar-db:5432/sonar
      SONAR_JDBC_USERNAME: sonar
      SONAR_JDBC_PASSWORD: '${SONAR_DB_SIFRE}'
      SONAR_ES_BOOTSTRAP_CHECKS_DISABLE: "true"
    ports:
      - "9000:9000"
    volumes:
      - ${VERI_DIZINI}/sonarqube/data:/opt/sonarqube/data
      - ${VERI_DIZINI}/sonarqube/extensions:/opt/sonarqube/extensions
      - ${VERI_DIZINI}/sonarqube/logs:/opt/sonarqube/logs
    ulimits:
      nofile:
        soft: 65536
        hard: 65536
EOF

docker compose -f "${VERI_DIZINI}/docker-compose.yml" up -d
tamam "Container'lar baslatildi"

bekle_http() {
  local ad="$1" url="$2" bekleme="$3" i=0
  bilgi "${ad} bekleniyor (en fazla ${bekleme} sn)..."
  while (( i < bekleme )); do
    if curl -fsS -o /dev/null "${url}" 2>/dev/null; then
      tamam "${ad} hazir (${i} sn)"
      return 0
    fi
    sleep 5; i=$((i+5))
    if (( i % 60 == 0 )); then bilgi "  ${i} sn gecti, bekleniyor..."; fi
  done
  hata "${ad} ${bekleme} saniyede hazir olmadi. Log: docker logs ${ad}"
}

bekle_http "gitlab" "http://localhost/-/readiness?all=1" 900
bekle_http "sonarqube" "http://localhost:9000/api/system/status" 600

# SonarQube UP durumuna gecene kadar bekle
for _ in $(seq 1 60); do
  durum="$(curl -fsS http://localhost:9000/api/system/status | jq -r .status 2>/dev/null || echo BEKLE)"
  [[ "${durum}" == "UP" ]] && break
  sleep 10
done
[[ "${durum:-}" == "UP" ]] || hata "SonarQube UP durumuna gecmedi (son durum: ${durum:-bilinmiyor})"
tamam "SonarQube UP"

# ---------------------------------------------------------------- 8. gitlab icerigi
adim "8/9 GitLab kullanicilari, grup ve projeler"

# Root icin API token uret (idempotent: ayni token degeri tekrar yazilir)
docker exec gitlab gitlab-rails runner "
  user = User.find_by_username('root')
  user.personal_access_tokens.where(name: 'egitim-bootstrap').delete_all
  token = user.personal_access_tokens.create!(scopes: ['api','read_repository','write_repository'], name: 'egitim-bootstrap', expires_at: 90.days.from_now)
  token.set_token('${GITLAB_ROOT_TOKEN}')
  token.save!
" >/dev/null
tamam "Root API token hazir"

gl_api() {
  local yontem="$1" yol="$2"; shift 2
  curl -fsS -X "${yontem}" -H "PRIVATE-TOKEN: ${GITLAB_ROOT_TOKEN}" "http://localhost/api/v4${yol}" "$@"
}

# Grup
GRUP_ID="$(gl_api GET "/groups?search=egitim" | jq -r '.[] | select(.path=="egitim") | .id' | head -1)"
if [[ -z "${GRUP_ID}" || "${GRUP_ID}" == "null" ]]; then
  GRUP_ID="$(gl_api POST "/groups" -d "name=egitim" -d "path=egitim" -d "visibility=internal" | jq -r .id)"
  tamam "Grup olusturuldu: egitim (id=${GRUP_ID})"
else
  tamam "Grup zaten var: egitim (id=${GRUP_ID})"
fi

for n in $(seq -w 1 "${KATILIMCI_SAYISI}"); do
  KULLANICI="katilimci${n}"
  KUL_ID="$(gl_api GET "/users?username=${KULLANICI}" | jq -r '.[0].id // empty')"
  if [[ -z "${KUL_ID}" ]]; then
    KUL_ID="$(gl_api POST "/users" \
      -d "email=${KULLANICI}@egitim.local" \
      -d "username=${KULLANICI}" \
      -d "name=Katilimci ${n}" \
      -d "password=${KATILIMCI_SIFRE}" \
      -d "skip_confirmation=true" | jq -r .id)"
    bilgi "kullanici olusturuldu: ${KULLANICI}"
  fi

  PROJE_ID="$(gl_api GET "/projects/egitim%2F${KULLANICI}-ctech-store" 2>/dev/null | jq -r '.id // empty')"
  if [[ -z "${PROJE_ID}" ]]; then
    PROJE_ID="$(gl_api POST "/projects" \
      -d "name=${KULLANICI}-ctech-store" \
      -d "path=${KULLANICI}-ctech-store" \
      -d "namespace_id=${GRUP_ID}" \
      -d "visibility=internal" \
      -d "initialize_with_readme=false" | jq -r .id)"
    bilgi "proje olusturuldu: egitim/${KULLANICI}-ctech-store"
  fi
  gl_api POST "/projects/${PROJE_ID}/members" -d "user_id=${KUL_ID}" -d "access_level=40" >/dev/null 2>&1 || true

  # Gun 9 GitOps labi icin ikinci repo
  KONF_ID="$(gl_api GET "/projects/egitim%2F${KULLANICI}-ctech-config" 2>/dev/null | jq -r '.id // empty')"
  if [[ -z "${KONF_ID}" ]]; then
    KONF_ID="$(gl_api POST "/projects" \
      -d "name=${KULLANICI}-ctech-config" \
      -d "path=${KULLANICI}-ctech-config" \
      -d "namespace_id=${GRUP_ID}" \
      -d "visibility=internal" \
      -d "initialize_with_readme=true" | jq -r .id)"
    bilgi "konfigurasyon reposu olusturuldu: egitim/${KULLANICI}-ctech-config"
  fi
  gl_api POST "/projects/${KONF_ID}/members" -d "user_id=${KUL_ID}" -d "access_level=40" >/dev/null 2>&1 || true
done
tamam "${KATILIMCI_SAYISI} katilimci icin kullanici ve 2 repo hazir"

# ---------------------------------------------------------------- 9. sonarqube icerigi
adim "9/9 SonarQube yapilandirmasi"
SONAR="http://localhost:9000"

if curl -fsS -u "admin:admin" "${SONAR}/api/authentication/validate" | jq -e '.valid == true' >/dev/null 2>&1; then
  curl -fsS -u "admin:admin" -X POST \
    "${SONAR}/api/users/change_password?login=admin&previousPassword=admin&password=${SONAR_ADMIN_SIFRE}" >/dev/null
  tamam "SonarQube admin sifresi degistirildi"
else
  tamam "SonarQube admin sifresi zaten degistirilmis"
fi

sq() { curl -fsS -u "admin:${SONAR_ADMIN_SIFRE}" "$@"; }

if ! sq "${SONAR}/api/qualitygates/list" | jq -e '.qualitygates[] | select(.name=="Ctech Gate")' >/dev/null 2>&1; then
  sq -X POST "${SONAR}/api/qualitygates/create?name=Ctech%20Gate" >/dev/null
  for kosul in \
      "metric=new_coverage&op=LT&error=60" \
      "metric=new_duplicated_lines_density&op=GT&error=3" \
      "metric=new_violations&op=GT&error=0" \
      "metric=new_security_rating&op=GT&error=1" \
      "metric=new_reliability_rating&op=GT&error=1"; do
    sq -X POST "${SONAR}/api/qualitygates/create_condition?gateName=Ctech%20Gate&${kosul}" >/dev/null
  done
  sq -X POST "${SONAR}/api/qualitygates/set_as_default?name=Ctech%20Gate" >/dev/null
  tamam "Quality gate olusturuldu ve varsayilan yapildi: Ctech Gate"
else
  tamam "Quality gate zaten var: Ctech Gate"
fi

if ! grep -q "SONAR_TOKEN=" "${SIFRE_DOSYASI}"; then
  SONAR_TOKEN="$(sq -X POST "${SONAR}/api/user_tokens/generate?name=egitim-$(date +%s)" | jq -r .token)"
  echo "SONAR_TOKEN='${SONAR_TOKEN}'" >> "${SIFRE_DOSYASI}"
  tamam "SonarQube analiz token'i uretildi"
else
  tamam "SonarQube analiz token'i zaten var"
fi

# ---------------------------------------------------------------- ozet
echo
adim "Kurulum tamamlandi"
cat <<EOF

  GitLab      : http://gitlab.egitim.local          (root / dosyadaki sifre)
  Registry    : registry.egitim.local:5050          (HTTP, TLS yok)
  SonarQube   : http://sonar.egitim.local:9000      (admin / dosyadaki sifre)
  Sifreler    : ${SIFRE_DOSYASI}

  Katilimci makinelerinde su komutu calistirin:
    sudo ./kurulum-katilimci.sh --egitmen-ip ${EGITMEN_IP} --katilimci katilimciNN

EOF

if [[ -x "${BETIK_DIZIN}/dogrula-ortam.sh" ]]; then
  adim "Ortam dogrulamasi"
  "${BETIK_DIZIN}/dogrula-ortam.sh" --rol ortak --egitmen-ip "${EGITMEN_IP}" || \
    uyari "Dogrulama betigi hata dondurdu, ciktiya bakin"
fi
