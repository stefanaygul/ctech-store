#!/usr/bin/env bash
#
# Calisma deposunu istenen gunun BASLANGIC durumuna getirir.
# Onceki gunleri tamamlayamamis katilimci bu betikle yetisir.
#
# Kullanim:
#   ./gun-baslangic.sh --gun 5
#   ./gun-baslangic.sh --gun 5 --repo ~/ctech-store
#   ./gun-baslangic.sh --gun 5 --zorla        # yerel degisiklikleri gozden cikar
#
# Ne yapar:
#   1. Depo yoksa uygulama/ dizininden olusturur.
#   2. 1..N-1 gunlerinin cozum dosyalarini sirayla uygular.
#   3. cozum/gun-<N-1> adinda bir dal olusturup commit atar.
#
set -euo pipefail

BETIK_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_KOK="$(cd "${BETIK_DIZIN}/.." && pwd)"

GUN=""
REPO="${HOME}/ctech-store"
ZORLA=0

renk_bilgi='\033[0;36m'; renk_ok='\033[0;32m'; renk_uyari='\033[0;33m'; renk_hata='\033[0;31m'; renk_yok='\033[0m'
adim()  { printf "${renk_bilgi}==> %s${renk_yok}\n" "$*"; }
bilgi() { printf "    %s\n" "$*"; }
tamam() { printf "${renk_ok}    [OK] %s${renk_yok}\n" "$*"; }
uyari() { printf "${renk_uyari}    [UYARI] %s${renk_yok}\n" "$*"; }
hata()  { printf "${renk_hata}[HATA] %s${renk_yok}\n" "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --gun)   GUN="${2:?gun numarasi gerekli}"; shift 2 ;;
    --repo)  REPO="${2:?dizin gerekli}"; shift 2 ;;
    --zorla) ZORLA=1; shift ;;
    -h|--help) sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) hata "Bilinmeyen parametre: $1" ;;
  esac
done

[[ "${GUN}" =~ ^([1-9]|10)$ ]] || hata "--gun 1 ile 10 arasinda olmali"

# Repo-ustu kopyalanmayacak klasorler (ayri depo ya da sadece okuma amacli ornekler)
HARIC=("ornekler" "konfig-repo")

adim "Gun ${GUN} baslangic durumu hazirlaniyor"
bilgi "Depo: ${REPO}"

# ------------------------------------------------------------ 1. depo
if [[ ! -d "${REPO}/.git" ]]; then
  adim "1/3 Depo olusturuluyor"
  mkdir -p "${REPO}"
  cp -R "${LAB_KOK}/uygulama/." "${REPO}/"
  rm -rf "${REPO}/api/node_modules" "${REPO}/api/coverage" "${REPO}/api/reports"
  git -C "${REPO}" init -q -b main
  git -C "${REPO}" add -A
  git -C "${REPO}" -c user.email="lab@egitim.local" -c user.name="lab" \
      commit -qm "ilk hal: Ctech Store uygulamasi"
  tamam "depo olusturuldu"
else
  adim "1/3 Mevcut depo kullanilacak"
  if [[ -n "$(git -C "${REPO}" status --porcelain)" ]]; then
    if [[ "${ZORLA}" -eq 1 ]]; then
      git -C "${REPO}" reset -q --hard
      git -C "${REPO}" clean -qfd
      uyari "yerel degisiklikler silindi (--zorla)"
    else
      git -C "${REPO}" status --short | head -10
      hata "Calisma agacinda commit edilmemis degisiklik var. Once commit edin ya da --zorla kullanin."
    fi
  fi
  tamam "calisma agaci temiz"
fi

# ------------------------------------------------------------ 2. dal
DAL="cozum/gun-$(printf '%02d' $((GUN - 1)))"
adim "2/3 Dal hazirlaniyor: ${DAL}"
if git -C "${REPO}" rev-parse --verify "${DAL}" >/dev/null 2>&1; then
  git -C "${REPO}" checkout -q "${DAL}"
  uyari "dal zaten vardi, uzerine yazilacak"
else
  git -C "${REPO}" checkout -q -B "${DAL}"
fi
tamam "dal aktif: ${DAL}"

# ------------------------------------------------------------ 3. cozumler
adim "3/3 Gun 1..$((GUN - 1)) cozumleri uygulaniyor"
UYGULANAN=0
for (( g = 1; g < GUN; g++ )); do
  KAYNAK="${LAB_KOK}/lablar/gun-$(printf '%02d' "${g}")/cozum"
  [[ -d "${KAYNAK}" ]] || continue

  BULUNAN=0
  while IFS= read -r dosya; do
    goreli="${dosya#"${KAYNAK}"/}"

    atla=0
    for h in "${HARIC[@]}"; do
      case "${goreli}" in "${h}/"*) atla=1 ;; esac
    done
    [[ "${atla}" -eq 1 ]] && continue

    mkdir -p "${REPO}/$(dirname "${goreli}")"
    cp "${dosya}" "${REPO}/${goreli}"
    BULUNAN=$((BULUNAN + 1))
  done < <(find "${KAYNAK}" -type f)

  if [[ "${BULUNAN}" -gt 0 ]]; then
    bilgi "gun-$(printf '%02d' "${g}") -> ${BULUNAN} dosya"
    UYGULANAN=$((UYGULANAN + BULUNAN))
  fi
done

if [[ "${UYGULANAN}" -eq 0 ]]; then
  tamam "uygulanacak cozum dosyasi yok (Gun 1 baslangici)"
else
  tamam "${UYGULANAN} dosya uygulandi"
fi

# Yer tutuculari kullanici adiyla degistir
if [[ -n "${KATILIMCI:-}" ]]; then
  while IFS= read -r dosya; do
    if grep -q "KATILIMCI" "${dosya}" 2>/dev/null; then
      sed -i.bak "s|KATILIMCI|${KATILIMCI}|g" "${dosya}" && rm -f "${dosya}.bak"
    fi
  done < <(find "${REPO}" -type f \( -name '*.yaml' -o -name '*.yml' \) -not -path '*/node_modules/*')
  tamam "KATILIMCI yer tutuculari '${KATILIMCI}' ile degistirildi"
else
  uyari "KATILIMCI ortam degiskeni verilmedi; manifestlerdeki KATILIMCI yer tutucusunu elle degistirin"
  bilgi "ornek: KATILIMCI=katilimci01 $0 --gun ${GUN}"
fi

# Vault parolasi bilerek .gitignore icinde, dolayisiyla cozum dallarinda
# tasinmaz. Yetisemeyen katilimci Gun 6 sonrasi ansible calistiramasin diye
# lab parolasini burada geri koyuyoruz.
if [[ "${GUN}" -ge 7 && -f "${REPO}/ansible/group_vars/app/vault.yml" ]]; then
  if [[ ! -f "${REPO}/ansible/.vault-pass" ]]; then
    printf 'lab-vault-parolasi\n' > "${REPO}/ansible/.vault-pass"
    chmod 600 "${REPO}/ansible/.vault-pass"
    tamam "ansible/.vault-pass geri konuldu (lab parolasi)"
  fi
fi

if [[ -n "$(git -C "${REPO}" status --porcelain)" ]]; then
  git -C "${REPO}" add -A
  git -C "${REPO}" -c user.email="lab@egitim.local" -c user.name="lab" \
      commit -qm "cozum: gun 1..$((GUN - 1)) sonu durumu"
  tamam "commit atildi"
fi

GUN_DIZINI="${LAB_KOK}/lablar/gun-$(printf '%02d' "${GUN}")"
if [[ -f "${GUN_DIZINI}/OKUBENI.md" ]]; then
  SONRAKI_DOSYA="OKUBENI.md"
else
  SONRAKI_DOSYA="LAB.md"
fi

echo
adim "Hazir"
cat <<EOF

  Depo   : ${REPO}
  Dal    : ${DAL}
  Sonraki: lablar/gun-$(printf '%02d' "${GUN}")/${SONRAKI_DOSYA}

  Kaldiginiz yerden devam edebilirsiniz. Dalinizi uzak depoya itmek isterseniz:
    git -C ${REPO} push -u origin ${DAL}

EOF
