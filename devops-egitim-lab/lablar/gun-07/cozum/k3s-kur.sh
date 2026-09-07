#!/usr/bin/env bash
#
# Tek dugumlu k3s cluster'i kurar ve egitim icin yapilandirir.
# Idempotenttir: kurulu ise yalnizca yapilandirmayi tazeler.
#
# Kullanim:
#   sudo ./k3s-kur.sh --egitmen-ip 10.0.0.10
#   sudo ./k3s-kur.sh --egitmen-ip 10.0.0.10 --kullanici katilimci01
#
set -euo pipefail

EGITMEN_IP=""
LINUX_KULLANICI="${SUDO_USER:-${USER}}"
K3S_SURUM="${K3S_SURUM:-v1.31.4+k3s1}"

renk_bilgi='\033[0;36m'; renk_ok='\033[0;32m'; renk_uyari='\033[0;33m'; renk_hata='\033[0;31m'; renk_yok='\033[0m'
adim()  { printf "${renk_bilgi}==> %s${renk_yok}\n" "$*"; }
bilgi() { printf "    %s\n" "$*"; }
tamam() { printf "${renk_ok}    [OK] %s${renk_yok}\n" "$*"; }
uyari() { printf "${renk_uyari}    [UYARI] %s${renk_yok}\n" "$*"; }
hata()  { printf "${renk_hata}[HATA] %s${renk_yok}\n" "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --egitmen-ip) EGITMEN_IP="${2:?deger gerekli}"; shift 2 ;;
    --kullanici)  LINUX_KULLANICI="${2:?deger gerekli}"; shift 2 ;;
    -h|--help)    sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) hata "Bilinmeyen parametre: $1" ;;
  esac
done

[[ "${EUID}" -eq 0 ]] || hata "Bu betik root ile calistirilmalidir: sudo $0 ..."
[[ -n "${EGITMEN_IP}" ]] || hata "--egitmen-ip gerekli"
id "${LINUX_KULLANICI}" >/dev/null 2>&1 || hata "Kullanici bulunamadi: ${LINUX_KULLANICI}"
EV_DIZINI="$(getent passwd "${LINUX_KULLANICI}" | cut -d: -f6)"

adim "k3s kurulumu"
bilgi "Surum      : ${K3S_SURUM}"
bilgi "Kullanici  : ${LINUX_KULLANICI}"
bilgi "Egitmen IP : ${EGITMEN_IP}"

# ---------------------------------------------------------------- 1. registry
adim "1/5 Registry ayari (TLS'siz)"
mkdir -p /etc/rancher/k3s
cat > /etc/rancher/k3s/registries.yaml <<EOF
# Egitim ortami: registry TLS'siz calisiyor.
# Uretimde bu dosya yerine gercek sertifika kullanilir.
mirrors:
  "registry.egitim.local:5050":
    endpoint:
      - "http://registry.egitim.local:5050"
configs:
  "registry.egitim.local:5050":
    tls:
      insecure_skip_verify: true
EOF
tamam "/etc/rancher/k3s/registries.yaml yazildi"

grep -q "registry.egitim.local" /etc/hosts || \
  echo "${EGITMEN_IP}  gitlab.egitim.local registry.egitim.local sonar.egitim.local" >> /etc/hosts

# ---------------------------------------------------------------- 2. kurulum
adim "2/5 k3s servisi"
if systemctl is-active --quiet k3s 2>/dev/null; then
  tamam "k3s zaten calisiyor: $(k3s --version | head -1)"
  systemctl restart k3s
  bilgi "registries.yaml degisikligi icin yeniden baslatildi"
else
  curl -sfL https://get.k3s.io | \
    INSTALL_K3S_VERSION="${K3S_SURUM}" \
    INSTALL_K3S_EXEC="server --write-kubeconfig-mode 644 --disable-cloud-controller" \
    sh -
  tamam "k3s kuruldu: $(k3s --version | head -1)"
fi

# ---------------------------------------------------------------- 3. kubeconfig
adim "3/5 kubeconfig"
install -d -o "${LINUX_KULLANICI}" -g "${LINUX_KULLANICI}" -m 0700 "${EV_DIZINI}/.kube"
install -o "${LINUX_KULLANICI}" -g "${LINUX_KULLANICI}" -m 0600 \
  /etc/rancher/k3s/k3s.yaml "${EV_DIZINI}/.kube/config"
tamam "${EV_DIZINI}/.kube/config hazir"

if ! command -v kubectl >/dev/null 2>&1; then
  ln -sf /usr/local/bin/k3s /usr/local/bin/kubectl
  tamam "kubectl bagi olusturuldu"
fi

# ---------------------------------------------------------------- 4. bekleme
adim "4/5 Cluster hazir olmasi bekleniyor"
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
for i in $(seq 1 60); do
  if kubectl get nodes 2>/dev/null | grep -q " Ready "; then
    tamam "dugum hazir (${i}0 sn icinde)"
    break
  fi
  sleep 10
done
kubectl get nodes | grep -q " Ready " || hata "Dugum Ready durumuna gecmedi: 'sudo journalctl -u k3s -n 50'"

bilgi "Sistem pod'lari bekleniyor..."
kubectl -n kube-system wait --for=condition=ready pod --all --timeout=300s >/dev/null 2>&1 || \
  uyari "Bazi sistem pod'lari hazir degil, asagidaki listeye bakin"

# ---------------------------------------------------------------- 5. dogrulama
adim "5/5 Dogrulama"
echo
kubectl get nodes -o wide
echo
kubectl -n kube-system get pods
echo

GECEN=0; TOPLAM=0
kontrol() {
  local ad="$1"; shift
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then
    printf "${renk_ok}[PASS] %s${renk_yok}\n" "${ad}"; GECEN=$((GECEN + 1))
  else
    printf "${renk_hata}[FAIL] %s${renk_yok}\n" "${ad}"
  fi
}

kontrol "Dugum Ready" bash -c 'kubectl get nodes | grep -q " Ready "'
kontrol "CoreDNS calisiyor" bash -c 'kubectl -n kube-system get pods | grep coredns | grep -q Running'
kontrol "Traefik ingress controller calisiyor" bash -c 'kubectl -n kube-system get pods | grep traefik | grep -q Running'
kontrol "metrics-server calisiyor (Gun 8 HPA icin gerekli)" bash -c 'kubectl top nodes'
kontrol "local-path depolama sinifi var (Gun 8 PVC icin gerekli)" bash -c 'kubectl get storageclass | grep -q local-path'
kontrol "Registry ayari yerinde" test -f /etc/rancher/k3s/registries.yaml

echo
printf "%s/%s kontrol gecti\n" "${GECEN}" "${TOPLAM}"
echo
cat <<EOF
  Cluster hazir.

  Kullanici olarak deneyin (sudo olmadan):
    kubectl get nodes
    kubectl get pods -A

  Kaldirmak icin:
    sudo /usr/local/bin/k3s-uninstall.sh

EOF
[[ "${GECEN}" -eq "${TOPLAM}" ]] || exit 1
