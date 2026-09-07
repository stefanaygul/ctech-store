#!/usr/bin/env bash
#
# Gun 2 Modul 1 demosu: Docker KULLANMADAN elle bir container uretmek.
#
# Amac: "container" diye bir cekirdek nesnesi olmadigini gostermek.
# Container = namespace + cgroup + kok dosya sistemi birlesimi.
#
# Kullanim:
#   sudo ./01-mini-container.sh            # adim adim, her adimda bekler
#   sudo ./01-mini-container.sh --hizli    # beklemeden calisir
#
set -euo pipefail

CALISMA="${CALISMA:-/tmp/mini-container}"
HIZLI=0
[[ "${1:-}" == "--hizli" ]] && HIZLI=1

mavi='\033[0;36m'; yesil='\033[0;32m'; sari='\033[0;33m'; yok='\033[0m'
baslik() { printf "\n${mavi}=== %s ===${yok}\n" "$*"; }
not()    { printf "${sari}%s${yok}\n" "$*"; }
ok()     { printf "${yesil}%s${yok}\n" "$*"; }
duraklat() { [[ "${HIZLI}" -eq 1 ]] && return 0; printf "\n(devam icin Enter) "; read -r _; }

[[ "${EUID}" -eq 0 ]] || { echo "Bu demo root gerektirir: sudo $0" >&2; exit 1; }
command -v unshare >/dev/null || { echo "unshare yok: apt install util-linux" >&2; exit 1; }
command -v docker  >/dev/null || { echo "docker yok (kok dosya sistemi uretmek icin gerekli)" >&2; exit 1; }

# ---------------------------------------------------------------------------
baslik "0. Once soru: 'container' cekirdekte bir nesne mi?"
cat <<'EOF'
Linux cekirdeginde "container" diye bir veri yapisi YOKTUR.
Su uc mekanizmanin birlikte kullanilmasina container diyoruz:

  1. namespace  -> surec neyi GORUR      (izolasyon)
  2. cgroup     -> surec ne kadar KULLANIR (kaynak siniri)
  3. kok dosya sistemi -> surec hangi DOSYALARI gorur

Simdi bunlari tek tek elle kuracagiz. Docker calistirmayacagiz.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "1. Her surecin zaten namespace'leri var"
echo "\$ ls -l /proc/self/ns/"
ls -l /proc/self/ns/ | awk 'NF>=11 {print "  " $9, $10, $11}'
cat <<'EOF'

Bu kabuk da bir namespace kumesinde calisiyor. Fark su: bu namespace'ler
sistemin varsayilan olanlari, yani herkesle PAYLASILIYOR.
Container yapmak, bu listeden bazilarini "kendine ait" hale getirmektir.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "2. PID namespace: surecleri gizlemek"
echo "\$ ps aux --no-headers | wc -l          (bu makinede kac surec goruyoruz)"
printf "  "; ps aux --no-headers | wc -l
echo
echo "\$ unshare --pid --fork --mount-proc ps aux"
unshare --pid --fork --mount-proc ps aux | sed 's/^/  /'
cat <<'EOF'

Ayni makine, ayni cekirdek. Tek fark: yeni bir PID namespace.
Icerideki surec kendini PID 1 saniyor ve baska hicbir sureci goremiyor.

Bu, Dockerfile'daki PID 1 tartismasinin temelidir: container icindeki
uygulamaniz PID 1 olur ve PID 1'in sinyal isleme sorumlulugu farklidir.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "3. UTS namespace: hostname'i ayirmak"
echo "\$ hostname"
printf "  "; hostname
echo "\$ unshare --uts bash -c 'hostname mini-container; hostname'"
unshare --uts bash -c 'hostname mini-container; hostname' | sed 's/^/  /'
echo "\$ hostname                                (disarisi degismedi)"
printf "  "; hostname
duraklat

# ---------------------------------------------------------------------------
baslik "4. Network namespace: agi ayirmak"
echo "\$ ip -o addr show                      (host'ta hangi adresler var)"
ip -o addr show | awk '{print "  " $2, $3, $4}'
echo
echo "\$ unshare --net ip -o addr show"
NS_ADRES="$(unshare --net ip -o addr show)"
if [[ -z "${NS_ADRES}" ]]; then
  echo "  (cikti bos - hicbir arayuzde IP adresi yok)"
else
  echo "${NS_ADRES}" | sed 's/^/  /'
fi
echo
echo "\$ unshare --net ip -o link show | grep -c UP    (kac arayuz ayakta)"
printf "  "; unshare --net ip -o link show | grep -c 'state UP' || true
cat <<'EOF'

Yeni network namespace'te tek bir IP adresi bile yok ve hicbir arayuz ayakta degil.
(Listede gorunen tunl0, gre0 gibi cihazlar yuklu cekirdek modullerinin
otomatik olusturdugu kapali cihazlardir; baglanti saglamazlar.)

Docker'in yaptigi ek is su: veth cifti olusturup birini docker0 bridge'ine,
digerini container'in namespace'ine koymak ve IP atamak.
Container IP'leri ve port yayinlama buradan gelir.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "5. Kok dosya sistemi: imaj aslinda bir tar dosyasidir"
rm -rf "${CALISMA}"; mkdir -p "${CALISMA}/rootfs"
echo "\$ docker export \$(docker create alpine:3.20) | tar -x -C ${CALISMA}/rootfs"
KAP="$(docker create alpine:3.20)"
docker export "${KAP}" | tar -x -C "${CALISMA}/rootfs"
docker rm "${KAP}" >/dev/null
printf "  "; ls "${CALISMA}/rootfs" | tr '\n' ' '; echo
cat <<'EOF'

Bir container imaji, sihirli bir bicim degil: dosya sistemi agacinin
tar arsividir (arti katman ve metadata bilgisi). Simdi bunu kok dizin
olarak kullanacagiz.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "6. Hepsini birlestir: elle yapilmis container"
cat > "${CALISMA}/rootfs/icerde.sh" <<'EOF'
#!/bin/sh
hostname mini-container
echo "  hangi dagitim : $(grep -m1 PRETTY_NAME /etc/os-release | cut -d'"' -f2)"
echo "  hostname      : $(hostname)"
echo "  gorunen surec : $(ps -eo pid= | wc -l) adet"
echo "  ag arayuzu    : $(ip -o link show 2>/dev/null | wc -l) adet"
echo "  kok dizin     : $(ls / | tr '\n' ' ')"
EOF
chmod +x "${CALISMA}/rootfs/icerde.sh"

echo "HOST tarafi:"
echo "  hangi dagitim : $(grep -m1 PRETTY_NAME /etc/os-release | cut -d'"' -f2)"
echo "  hostname      : $(hostname)"
echo "  gorunen surec : $(ps -eo pid= | wc -l) adet"
echo "  IP adresi     : $(ip -o addr show | wc -l) adet"
echo
echo "\$ unshare --pid --fork --mount --uts --ipc --net --mount-proc \\"
echo "      chroot ${CALISMA}/rootfs /icerde.sh"
echo
echo "CONTAINER tarafi:"
unshare --pid --fork --mount --uts --ipc --net --mount-proc \
  chroot "${CALISMA}/rootfs" /icerde.sh
echo
ok "Docker calistirmadik. Bu bir container."
cat <<'EOF'

'docker run' bu adimlarin hepsini tek komutta yapar, ustune sunlari ekler:
  - katmanli dosya sistemi (bir sonraki demo)
  - cgroup ile kaynak siniri (ucuncu demo)
  - veth cifti ve bridge ile ag baglantisi
  - imaj cekme, isim/etiket yonetimi, yasam dongusu
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "7. Temizlik"
rm -rf "${CALISMA}"
ok "Bitti. ${CALISMA} silindi."
