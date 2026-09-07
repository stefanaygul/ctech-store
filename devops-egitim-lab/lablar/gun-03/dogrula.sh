#!/usr/bin/env bash
#
# Gun 3 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum lablari
#   ./dogrula.sh 2      # sadece Modul 2 labi
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
ETIKET="ctech-api:dogrulama"
BOYUT_HEDEF_MB=300

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}

[[ -d "${REPO}" ]] || { echo "[FAIL] ${REPO} yok"; echo "0/1 kontrol gecti"; exit 1; }

# ------------------------------------------------------------------ Gun 3 Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: multi-stage build ---"

  kontrol "Dockerfile iki asamali" \
          "Dockerfile'da tek FROM satiri var - multi-stage uygulanmamis" \
          -- bash -c "[ \"\$(grep -c '^FROM ' '${REPO}/api/Dockerfile')\" -ge 2 ]"

  kontrol "Calisma zamani asamasi alpine tabanli" \
          "Son FROM satiri alpine degil - boyut hedefi tutmaz" \
          -- bash -c "grep '^FROM ' '${REPO}/api/Dockerfile' | tail -1 | grep -q alpine"

  kontrol "Bagimliliklar onceki asamadan kopyalaniyor" \
          "COPY --from=... satiri yok - multi-stage'in faydasi kullanilmiyor" \
          -- grep -q -- "--from=" "${REPO}/api/Dockerfile"

  kontrol "HEALTHCHECK tanimli" \
          "Dockerfile'da HEALTHCHECK yok" \
          -- grep -q "^HEALTHCHECK" "${REPO}/api/Dockerfile"

  TOPLAM=$((TOPLAM + 1))
  if docker build -q -t "${ETIKET}" "${REPO}/api" >/dev/null 2>&1; then
    pass "Imaj build edilebiliyor"
  else
    fail "docker build basarisiz - komutu elle calistirip hatayi okuyun"
  fi

  TOPLAM=$((TOPLAM + 1))
  BAYT="$(docker image inspect "${ETIKET}" --format '{{.Size}}' 2>/dev/null || echo 0)"
  OKUNUR="$(docker images "${ETIKET}" --format '{{.Size}}' 2>/dev/null | head -1)"
  MB=$(( BAYT / 1024 / 1024 ))
  if [[ "${MB}" -gt 0 && "${MB}" -lt "${BOYUT_HEDEF_MB}" ]]; then
    pass "Imaj boyutu hedefin altinda (${OKUNUR:-${MB} MB}, hedef ${BOYUT_HEDEF_MB} MB)"
  else
    fail "Imaj boyutu ${OKUNUR:-${MB} MB} - ${BOYUT_HEDEF_MB} MB hedefinin ustunde, multi-stage eksik olabilir"
  fi

  TOPLAM=$((TOPLAM + 1))
  UID_DEGERI="$(docker run --rm --entrypoint sh "${ETIKET}" -c 'id -u' 2>/dev/null | tr -d '[:space:]')"
  if [[ -n "${UID_DEGERI}" && "${UID_DEGERI}" != "0" ]]; then
    pass "Imaj root olmayan kullanici ile calisiyor (uid ${UID_DEGERI})"
  else
    fail "Imaj root ile calisiyor - USER satiri eksik"
  fi

  TOPLAM=$((TOPLAM + 1))
  docker rm -f dogrulama-api >/dev/null 2>&1
  docker run -d --name dogrulama-api -p 3997:3000 "${ETIKET}" >/dev/null 2>&1
  HAZIR=0
  for _ in $(seq 1 20); do
    curl -fsS -m 2 -o /dev/null http://127.0.0.1:3997/health 2>/dev/null && { HAZIR=1; break; }
    sleep 1
  done
  [[ "${HAZIR}" -eq 1 ]] && pass "Kucultulmus imaj calisiyor ve /health 200 donuyor" \
                          || fail "Kucultulmus imaj calismiyor - 'docker logs dogrulama-api'"
  docker rm -f dogrulama-api >/dev/null 2>&1
fi

# ------------------------------------------------------------------ Gun 3 Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: compose ---"

  kontrol "docker-compose.yml olusturulmus" \
          "Depo kokunde docker-compose.yml yok" \
          -- test -f "${REPO}/docker-compose.yml"

  kontrol "Compose dosyasi gecerli" \
          "docker compose config hata veriyor - YAML ya da alan hatasi var" \
          -- bash -c "cd '${REPO}' && docker compose config"

  kontrol "Dort servis de tanimli" \
          "api, web, postgres, redis servislerinden biri eksik" \
          -- bash -c "cd '${REPO}' && docker compose config --services | sort | tr '\n' ' ' | grep -q 'api postgres redis web'"

  kontrol "Veri tabani icin named volume tanimli" \
          "pgdata volume'u yok - postgres verisi container ile birlikte silinir" \
          -- bash -c "cd '${REPO}' && docker compose config --volumes | grep -q ."

  kontrol "api, postgres saglikli olmadan baslamiyor" \
          "depends_on icinde service_healthy kosulu yok - api hazir olmayan veri tabanina baglanmaya calisir" \
          -- grep -q "service_healthy" "${REPO}/docker-compose.yml"

  # Calisan yigin uzerinde gercek testler
  TOPLAM=$((TOPLAM + 1))
  CALISAN="$(cd "${REPO}" && docker compose ps --status running --format '{{.Service}}' 2>/dev/null | wc -l | tr -d ' ')"
  if [[ "${CALISAN}" -ge 4 ]]; then
    pass "Dort servis de calisiyor"
  else
    fail "Yigin ayakta degil (${CALISAN}/4 servis) - 'docker compose up -d --build' calistirin"
  fi

  TOPLAM=$((TOPLAM + 1))
  READY="$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:3000/ready 2>/dev/null)"
  if [[ "${READY}" == "200" ]]; then
    pass "/ready 200 donuyor (postgres ve redis baglantisi kurulmus)"
  else
    fail "/ready ${READY:-yanit yok} donuyor - bagimliliklara baglanilamiyor, 'docker compose logs api'"
  fi

  TOPLAM=$((TOPLAM + 1))
  if curl -fsS -m 5 http://127.0.0.1:3000/api/products 2>/dev/null | grep -q '"Mekanik Klavye"'; then
    pass "Urun listesi veri tabanindan geliyor"
  else
    fail "Urun listesi bos - db/init.sql calismamis olabilir ('docker compose down -v' sonra tekrar up)"
  fi

  TOPLAM=$((TOPLAM + 1))
  curl -fsS -m 5 -o /dev/null http://127.0.0.1:3000/api/products 2>/dev/null
  KAYNAK="$(curl -fsS -m 5 http://127.0.0.1:3000/api/products 2>/dev/null | sed -n 's/.*"source":"\([a-z]*\)".*/\1/p')"
  if [[ "${KAYNAK}" == "cache" ]]; then
    pass "Ikinci istek cache'ten geliyor (redis calisiyor)"
  else
    fail "Cache calismiyor (source=${KAYNAK:-yok}) - redis baglantisini kontrol edin"
  fi

  TOPLAM=$((TOPLAM + 1))
  SIPARIS="$(curl -s -m 8 -X POST http://127.0.0.1:3000/api/orders \
      -H 'Content-Type: application/json' \
      -d '{"customer":"Dogrulama","items":[{"productId":1,"quantity":1}]}' 2>/dev/null)"
  if echo "${SIPARIS}" | grep -q '"status":"CREATED"'; then
    pass "Siparis olusturulabiliyor (yazma yolu calisiyor)"
  else
    fail "Siparis olusturulamadi - yaniti elle inceleyin"
  fi

  TOPLAM=$((TOPLAM + 1))
  WEB="$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/ 2>/dev/null)"
  if [[ "${WEB}" == "200" ]]; then
    pass "Web arayuzu 200 donuyor"
  else
    fail "Web arayuzu ${WEB:-yanit yok} donuyor - 'docker compose logs web'"
  fi

  kontrol "docker-compose.yml git'e eklenmis" \
          "docker-compose.yml commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files --error-unmatch docker-compose.yml"
fi

# ------------------------------------------------------------------ Gun 3 Modul 4
# ------------------------------------------------------------------ Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: registry ve surum stratejisi ---"

  kontrol "Registry'ye kimlik dogrulanmis" \
          "registry.egitim.local:5050 icin docker login yapilmamis" \
          -- bash -c "grep -q 'registry.egitim.local:5050' \"\${HOME}/.docker/config.json\" 2>/dev/null"

  kontrol "Test registry'si temizlenmis" \
          "test-registry container'i hala calisiyor - 'docker rm -f test-registry'" \
          -- bash -c "! docker inspect test-registry >/dev/null 2>&1"

  TOPLAM=$((TOPLAM + 1))
  SHA="$(git -C "${REPO}" rev-parse --short HEAD 2>/dev/null)"
  ETIKETLER="$(docker images --format '{{.Repository}}:{{.Tag}}' 2>/dev/null | grep 'ctech-store/api' || true)"
  if echo "${ETIKETLER}" | grep -q ":${SHA}$"; then
    pass "Imaj commit SHA ile etiketlenmis (${SHA})"
  else
    fail "Commit SHA etiketi bulunamadi - degismeyen etiket kullanilmamis"
  fi

  TOPLAM=$((TOPLAM + 1))
  SURUM="$(python3 -c "import json;print(json.load(open('${REPO}/api/package.json'))['version'])" 2>/dev/null)"
  if echo "${ETIKETLER}" | grep -q ":${SURUM}$"; then
    pass "Imaj semantik surum ile etiketlenmis (${SURUM})"
  else
    fail "Surum etiketi (${SURUM:-?}) bulunamadi"
  fi

  TOPLAM=$((TOPLAM + 1))
  if [[ "$(echo "${ETIKETLER}" | grep -c .)" -ge 3 ]]; then
    pass "Ucul etiketleme uygulanmis ($(echo "${ETIKETLER}" | grep -c .) etiket)"
  else
    fail "En az uc etiket bekleniyordu (commit SHA, surum, dal adi)"
  fi
fi

if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: imaj guvenligi ---"

  kontrol "trivy kurulu" \
          "trivy bulunamadi" \
          -- trivy --version

  kontrol "Isletim sistemi paketleri guncelleniyor" \
          "Dockerfile'da 'apk upgrade' satiri yok - duzeltmesi yayinlanmis OS bulgulari duruyor" \
          -- bash -c "grep -qE 'apk .*upgrade' '${REPO}/api/Dockerfile'"

  TOPLAM=$((TOPLAM + 1))
  docker build -q -t "${ETIKET}" "${REPO}/api" >/dev/null 2>&1
  OS_BULGU="$(trivy image --scanners vuln --severity HIGH,CRITICAL --quiet --format json "${ETIKET}" 2>/dev/null \
    | python3 -c "
import sys,json
try:
    d=json.load(sys.stdin)
except Exception:
    print(-1); raise SystemExit
t=0
for r in d.get('Results',[]):
    if r.get('Class')=='os-pkgs':
        t+=len(r.get('Vulnerabilities') or [])
print(t)
" 2>/dev/null)"
  if [[ "${OS_BULGU}" == "0" ]]; then
    pass "Isletim sistemi katmaninda HIGH/CRITICAL bulgu yok"
  elif [[ "${OS_BULGU}" == "-1" || -z "${OS_BULGU}" ]]; then
    fail "Tarama calistirilamadi - 'trivy image --download-db-only' deneyin"
  else
    fail "Isletim sistemi katmaninda ${OS_BULGU} HIGH/CRITICAL bulgu var - 'apk upgrade' eklenmemis ya da build onbellekten geldi"
  fi

  TOPLAM=$((TOPLAM + 1))
  TUM_BULGU="$(trivy image --scanners vuln --severity HIGH,CRITICAL --quiet --format json "${ETIKET}" 2>/dev/null \
    | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(-1); raise SystemExit
print(sum(len(r.get('Vulnerabilities') or []) for r in d.get('Results',[])))
" 2>/dev/null)"
  if [[ -n "${TUM_BULGU}" && "${TUM_BULGU}" != "-1" ]]; then
    echo "[BILGI] Toplam HIGH/CRITICAL bulgu: ${TUM_BULGU} (kalanlar bagimlilik kaynakli, Gun 9'da ele alinacak)"
    pass "Bulgu sayisi olculebiliyor"
  else
    fail "Bulgu sayisi okunamadi"
  fi
fi

docker rmi "${ETIKET}" >/dev/null 2>&1
echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] && exit 0 || exit 1
