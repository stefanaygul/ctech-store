#!/usr/bin/env bash
#
# Egitim ortamini temizler.
#
# Kullanim:
#   ./temizlik.sh --gun-basi          # gunluk sifirlama: uygulama kaynaklarini siler, altyapiyi birakir
#   ./temizlik.sh --egitim-sonu       # her seyi siler (k3s dahil), imajlari birakir
#   ./temizlik.sh --egitim-sonu --imajlari-da-sil
#
set -uo pipefail

MOD=""
IMAJLARI_SIL=0

renk_bilgi='\033[0;36m'; renk_ok='\033[0;32m'; renk_uyari='\033[0;33m'; renk_yok='\033[0m'
adim()  { printf "${renk_bilgi}==> %s${renk_yok}\n" "$*"; }
tamam() { printf "${renk_ok}    [OK] %s${renk_yok}\n" "$*"; }
uyari() { printf "${renk_uyari}    [UYARI] %s${renk_yok}\n" "$*"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --gun-basi)       MOD="gun-basi"; shift ;;
    --egitim-sonu)    MOD="egitim-sonu"; shift ;;
    --imajlari-da-sil) IMAJLARI_SIL=1; shift ;;
    -h|--help)        sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Bilinmeyen parametre: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "${MOD}" ]]; then
  echo "--gun-basi ya da --egitim-sonu secmelisiniz." >&2
  exit 2
fi

echo
uyari "Bu betik kaynak siler. Mod: ${MOD}"
read -r -p "Devam edilsin mi? (evet/hayir) " onay
[[ "${onay}" == "evet" ]] || { echo "Iptal edildi."; exit 0; }
echo

# ------------------------------------------------------------ gun basi
adim "Uygulama container'lari ve compose yiginlari"
UYGULAMA_DIZINI="${HOME}/ctech-store"
if [[ -f "${UYGULAMA_DIZINI}/docker-compose.yml" ]]; then
  (cd "${UYGULAMA_DIZINI}" && docker compose down -v >/dev/null 2>&1) \
    && tamam "compose kapatildi: ${UYGULAMA_DIZINI}"
fi

for ad in ctech-chaos ctech-slow ctech-dead v2test; do
  docker rm -f "${ad}" >/dev/null 2>&1 && tamam "container silindi: ${ad}"
done

if command -v kubectl >/dev/null 2>&1 && kubectl get nodes >/dev/null 2>&1; then
  adim "Kubernetes kaynaklari"
  for ns in ctech ctech-bozuk ctech-helm; do
    kubectl delete namespace "${ns}" --ignore-not-found --wait=false >/dev/null 2>&1 \
      && tamam "namespace siliniyor: ${ns}"
  done
  kubectl -n ctech delete deployment yuk-ureteci olay-trafik --ignore-not-found >/dev/null 2>&1 || true
fi

adim "Calisma agacindaki gecici degisiklikler"
if [[ -d "${HOME}/ctech-store/.git" ]]; then
  git -C "${HOME}/ctech-store" status --porcelain | head -5
  uyari "Yukaridaki degisiklikler silinmedi. Gerekiyorsa: git -C ~/ctech-store checkout -- ."
fi

if [[ "${MOD}" == "gun-basi" ]]; then
  echo
  adim "Gun basi temizligi bitti"
  echo "    Altyapi (k3s, runner, ansible hedefleri, imajlar) korundu."
  exit 0
fi

# ------------------------------------------------------------ egitim sonu
adim "Kubernetes: izleme, loglama ve GitOps"
if command -v kubectl >/dev/null 2>&1 && kubectl get nodes >/dev/null 2>&1; then
  kubectl delete namespace izleme argocd --ignore-not-found --wait=false >/dev/null 2>&1 || true
  tamam "izleme ve argocd namespace'leri siliniyor"
fi

adim "k3s"
if [[ -x /usr/local/bin/k3s-uninstall.sh ]]; then
  sudo /usr/local/bin/k3s-uninstall.sh >/dev/null 2>&1 && tamam "k3s kaldirildi"
else
  uyari "k3s-uninstall.sh bulunamadi, atlandi"
fi

adim "GitLab Runner kaydi"
if command -v gitlab-runner >/dev/null 2>&1; then
  sudo gitlab-runner unregister --all-runners >/dev/null 2>&1 && tamam "runner kayitlari silindi"
fi

adim "Ansible hedefleri ve yardimci container'lar"
for ad in ctech-app1 ctech-app2 ctech-db ctech-cache; do
  docker rm -f "${ad}" >/dev/null 2>&1 && tamam "silindi: ${ad}"
done
docker network rm ctech-lab >/dev/null 2>&1 && tamam "ctech-lab agi silindi"

adim "Kimlik bilgileri"
rm -f "${HOME}/.docker/config.json" 2>/dev/null && tamam "docker kimlik bilgileri silindi"
rm -f "${HOME}/.ssh/ctech_lab" "${HOME}/.ssh/ctech_lab.pub" 2>/dev/null && tamam "lab SSH anahtari silindi"
uyari "Egitmen sunucusundaki ortam/.olusan-sifreler.txt dosyasini elle silin."

if [[ "${IMAJLARI_SIL}" -eq 1 ]]; then
  adim "Container imajlari"
  docker system prune -af --volumes >/dev/null 2>&1 && tamam "kullanilmayan imaj ve volume'ler silindi"
else
  adim "Container imajlari korundu"
  echo "    Silmek icin: ./temizlik.sh --egitim-sonu --imajlari-da-sil"
fi

echo
adim "Egitim sonu temizligi bitti"
docker system df 2>/dev/null | head -5
