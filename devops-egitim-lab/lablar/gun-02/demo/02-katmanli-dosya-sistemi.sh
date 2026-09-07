#!/usr/bin/env bash
#
# Gun 2 Modul 1 demosu: Imaj katmanlari ve union filesystem.
#
# Amac: "Dockerfile'a RUN rm gizli.txt yazarsam dosya imajdan silinir"
# yanilgisini bir kez ve kalici olarak kirmak.
#
# Kullanim: sudo ./02-katmanli-dosya-sistemi.sh [--hizli]
#
set -euo pipefail

CALISMA="${CALISMA:-/tmp/katman-demo}"
HIZLI=0
[[ "${1:-}" == "--hizli" ]] && HIZLI=1

mavi='\033[0;36m'; yesil='\033[0;32m'; kirmizi='\033[0;31m'; yok='\033[0m'
baslik() { printf "\n${mavi}=== %s ===${yok}\n" "$*"; }
ok()     { printf "${yesil}%s${yok}\n" "$*"; }
dikkat() { printf "${kirmizi}%s${yok}\n" "$*"; }
duraklat() { [[ "${HIZLI}" -eq 1 ]] && return 0; printf "\n(devam icin Enter) "; read -r _; }

[[ "${EUID}" -eq 0 ]] || { echo "Bu demo root gerektirir: sudo $0" >&2; exit 1; }

temizle() {
  umount "${CALISMA}/birlesik" 2>/dev/null || true
  umount "${CALISMA}" 2>/dev/null || true
  rm -rf "${CALISMA}" 2>/dev/null || true
}
trap temizle EXIT

# ---------------------------------------------------------------------------
baslik "1. Uc katman kuralim"
temizle; mkdir -p "${CALISMA}"
mount -t tmpfs tmpfs "${CALISMA}"
mkdir -p "${CALISMA}"/{katman1,katman2,ust,is,birlesik}

echo "temel imajdan gelen dosya" > "${CALISMA}/katman1/a.txt"
echo "birinci katmanin surumu"   > "${CALISMA}/katman1/ortak.txt"
echo "PAROLA=cok-gizli"          > "${CALISMA}/katman1/gizli.txt"

echo "ikinci katmanin surumu"    > "${CALISMA}/katman2/ortak.txt"
echo "ikinci katmandan gelen"    > "${CALISMA}/katman2/b.txt"

echo "  katman1 (alt, salt okunur) : $(ls "${CALISMA}/katman1" | tr '\n' ' ')"
echo "  katman2 (alt, salt okunur) : $(ls "${CALISMA}/katman2" | tr '\n' ' ')"
echo "  ust     (yazilabilir)      : (bos)"
cat <<'EOF'

Bir imajin her Dockerfile talimati bir katman uretir. Katmanlar SALT OKUNURDUR.
Container calistiginda en uste bir YAZILABILIR katman eklenir.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "2. Katmanlari birlestir (overlayfs)"
echo "\$ mount -t overlay overlay \\"
echo "    -o lowerdir=katman2:katman1,upperdir=ust,workdir=is birlesik"
mount -t overlay overlay \
  -o "lowerdir=${CALISMA}/katman2:${CALISMA}/katman1,upperdir=${CALISMA}/ust,workdir=${CALISMA}/is" \
  "${CALISMA}/birlesik"
ok "  baglandi"
echo
echo "  birlesik gorunum: $(ls "${CALISMA}/birlesik" | tr '\n' ' ')"
cat <<'EOF'

Container'in gordugu dosya sistemi budur. Uc dizin tek bir agac gibi gorunuyor.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "3. Ayni adli dosyada hangi katman kazanir"
echo "  katman1/ortak.txt : $(cat "${CALISMA}/katman1/ortak.txt")"
echo "  katman2/ortak.txt : $(cat "${CALISMA}/katman2/ortak.txt")"
echo "  container gorur   : $(cat "${CALISMA}/birlesik/ortak.txt")"
echo
echo "  Ust katman kazanir. Dockerfile'da sonraki talimat oncekini golgeler."
duraklat

# ---------------------------------------------------------------------------
baslik "4. Yazma nereye gider"
echo "container icinde yazildi" > "${CALISMA}/birlesik/yeni.txt"
echo "  ust katman  : $(ls "${CALISMA}/ust" | tr '\n' ' ')"
echo "  katman1     : $(ls "${CALISMA}/katman1" | tr '\n' ' ')"
echo "  katman2     : $(ls "${CALISMA}/katman2" | tr '\n' ' ')"
cat <<'EOF'

Yazma yalnizca ust katmana gitti. Alt katmanlara dokunulmadi.
Bu yuzden ayni imajdan 100 container calistirmak 100 kopya yer kaplamaz.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "5. ASIL DERS: alt katmandaki dosyayi silmek"
echo "\$ rm birlesik/gizli.txt"
rm "${CALISMA}/birlesik/gizli.txt"
echo
echo "  container artik goruyor mu : $(ls "${CALISMA}/birlesik" | tr '\n' ' ')"
dikkat "  katman1'de hala duruyor mu : $(ls "${CALISMA}/katman1" | tr '\n' ' ')"
echo "  icerigi                    : $(cat "${CALISMA}/katman1/gizli.txt")"
echo
echo "  ust katmana ne yazildi:"
ls -l "${CALISMA}/ust/gizli.txt" | awk '{print "    tip=" substr($1,1,1) " (c = karakter cihazi, 0:0)  ad=" $NF}'
cat <<'EOF'

Silme islemi dosyayi silmez. Ust katmana bir "whiteout" isareti koyar.
Alt katmandaki dosya oldugu gibi durur.

Somut sonuc:

    FROM node:20
    COPY . .              <- .env dosyasi da kopyalandi, KATMAN 2 icinde
    RUN rm .env           <- KATMAN 3'e whiteout isareti eklendi

  Bu imajdan .env okunabilir:
    docker save imaj | tar -x  ...  ve katman 2'yi acin.

  Dogru cozum: dosyayi hic kopyalamamak (.dockerignore) ya da
  multi-stage build ile o katmani son imaja tasimamak.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "6. Gercek bir imajda ayni seyi gorelim"
if command -v docker >/dev/null 2>&1; then
  echo "\$ docker history node:20-alpine --format '{{.Size}}\t{{.CreatedBy}}' | head -5"
  docker history node:20-alpine --no-trunc --format '{{.Size}}|{{.CreatedBy}}' 2>/dev/null \
    | head -5 | awk -F'|' '{printf "  %-10s %.70s\n", $1, $2}' \
    || echo "  (imaj yerelde yok: docker pull node:20-alpine)"
  echo
  echo "  Her satir bir katman. Boyutu olan katmanlar dosya ekliyor."
else
  echo "  (docker yok, bu adim atlandi)"
fi

echo
ok "Demo bitti."
