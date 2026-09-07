#!/usr/bin/env bash
#
# Gun 3 Modul 4 demosu: Katman arkeolojisi ve secret sizintisi.
#
# Amac: "RUN rm sir.txt yazdim, dosya imajdan silindi" yanilgisini
# imajin kendisini acarak kirmak.
#
# Kullanim: ./01-katman-arkeolojisi.sh [--hizli]
#
set -euo pipefail

CALISMA="${CALISMA:-/tmp/katman-arkeolojisi}"
ETIKET="arkeoloji-demo:1"
HIZLI=0
[[ "${1:-}" == "--hizli" ]] && HIZLI=1

mavi='\033[0;36m'; yesil='\033[0;32m'; kirmizi='\033[0;31m'; yok='\033[0m'
baslik() { printf "\n${mavi}=== %s ===${yok}\n" "$*"; }
ok()     { printf "${yesil}%s${yok}\n" "$*"; }
dikkat() { printf "${kirmizi}%s${yok}\n" "$*"; }
duraklat() { [[ "${HIZLI}" -eq 1 ]] && return 0; printf "\n(devam icin Enter) "; read -r _; }

command -v docker >/dev/null || { echo "docker gerekli" >&2; exit 1; }
temizle() { docker rmi -f "${ETIKET}" >/dev/null 2>&1 || true; rm -rf "${CALISMA}"; }
trap temizle EXIT

# ---------------------------------------------------------------------------
baslik "1. Klasik yanlis: sirri kopyala, sonra sil"
rm -rf "${CALISMA}"; mkdir -p "${CALISMA}/cikar"
echo "PAROLA=cok-gizli-deger-123" > "${CALISMA}/gizli.env"
cat > "${CALISMA}/Dockerfile" <<'EOF'
FROM alpine:3.20
COPY gizli.env /app/gizli.env
RUN echo "islem yapildi" > /app/sonuc.txt
RUN rm /app/gizli.env
EOF
cat "${CALISMA}/Dockerfile" | sed 's/^/  /'
echo
echo "  Sahada cok yazilan bir kalip: sirri kopyala, kullan, sil."
duraklat

# ---------------------------------------------------------------------------
baslik "2. Container icinde dosya gercekten yok"
docker build -q -t "${ETIKET}" "${CALISMA}" >/dev/null
echo "\$ docker run --rm ${ETIKET} ls -la /app"
docker run --rm "${ETIKET}" ls -la /app | sed 's/^/  /'
echo
echo "\$ docker run --rm ${ETIKET} cat /app/gizli.env"
docker run --rm "${ETIKET}" cat /app/gizli.env 2>&1 | sed 's/^/  /' || true
echo
ok "  Dosya yok. Buraya kadar her sey yolunda gorunuyor."
duraklat

# ---------------------------------------------------------------------------
baslik "3. Ama imaj bir arsivdir; acalim"
echo "\$ docker save ${ETIKET} -o imaj.tar && tar -xf imaj.tar"
docker save "${ETIKET}" -o "${CALISMA}/imaj.tar"
tar -xf "${CALISMA}/imaj.tar" -C "${CALISMA}/cikar"
KATMAN="$(find "${CALISMA}/cikar" -type f -path '*blobs*' | wc -l | tr -d ' ')"
echo "  arsivde ${KATMAN} adet nesne var (katmanlar, manifest, config)"
duraklat

# ---------------------------------------------------------------------------
baslik "4. Katmanlarda silinen dosyayi arayalim"
BULUNDU=0
while IFS= read -r blob; do
  if tar -tf "${blob}" 2>/dev/null | grep -q 'app/gizli.env'; then
    echo "  katman: $(basename "${blob}" | cut -c1-20)..."
    printf "  icerik: "
    tar -xOf "${blob}" app/gizli.env 2>/dev/null
    BULUNDU=1
  fi
done < <(find "${CALISMA}/cikar" -type f -path '*blobs*')

echo
if [[ "${BULUNDU}" -eq 1 ]]; then
  dikkat "  Sir imajin icinde, okunabilir halde duruyor."
else
  echo "  Bulunamadi (bu beklenen sonuc degil, imaj bicimi degismis olabilir)."
fi
duraklat

# ---------------------------------------------------------------------------
baslik "5. Neden"
cat <<'EOF'
  Union filesystem'de silme, dosyayi yok etmez. Ust katmana bir "whiteout"
  isareti koyar. Alt katman degismez ve arsivde oldugu gibi kalir.

  Bu imaji registry'ye ittiginizde sirri da itmis olursunuz.
  Registry'ye erisimi olan herkes bu dosyayi okuyabilir.

  Uc dogru cozum:

  1. Dosyayi hic kopyalamayin
       .dockerignore icine ekleyin

  2. Build sirasinda gerekiyorsa BuildKit secret mount kullanin
       RUN --mount=type=secret,id=env  cat /run/secrets/env
       (dosya hicbir katmana yazilmaz)

  3. Multi-stage: sirri yalnizca ilk asamada kullanin, son imaja tasimayin
       FROM alpine AS derleme
       COPY gizli.env .
       RUN ...
       FROM alpine
       COPY --from=derleme /app/sonuc.txt .

  Ve her durumda: sir zaten sizdiysa YAPILACAK ILK IS onu iptal etmektir.
  Imaji ya da git gecmisini temizlemek ikinci istir.
EOF
duraklat

# ---------------------------------------------------------------------------
baslik "6. Dogru cozumu deneyelim: multi-stage"
cat > "${CALISMA}/Dockerfile.dogru" <<'EOF'
FROM alpine:3.20 AS derleme
COPY gizli.env /tmp/gizli.env
RUN echo "islem yapildi" > /tmp/sonuc.txt

FROM alpine:3.20
COPY --from=derleme /tmp/sonuc.txt /app/sonuc.txt
EOF
cat "${CALISMA}/Dockerfile.dogru" | sed 's/^/  /'
docker build -q -f "${CALISMA}/Dockerfile.dogru" -t "${ETIKET}" "${CALISMA}" >/dev/null
rm -rf "${CALISMA}/cikar"; mkdir -p "${CALISMA}/cikar"
rm -f "${CALISMA}/imaj.tar"
docker save "${ETIKET}" -o "${CALISMA}/imaj.tar"
tar -xf "${CALISMA}/imaj.tar" -C "${CALISMA}/cikar"

BULUNDU=0
while IFS= read -r blob; do
  tar -tf "${blob}" 2>/dev/null | grep -q 'gizli.env' && BULUNDU=1
done < <(find "${CALISMA}/cikar" -type f -path '*blobs*')

if [[ "${BULUNDU}" -eq 0 ]]; then
  ok "  Katmanlarda gizli.env YOK. Sir son imaja hic girmedi."
else
  dikkat "  Hala bulunuyor - Dockerfile'i kontrol edin."
fi

echo
ok "Demo bitti."
