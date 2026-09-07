#!/usr/bin/env bash
#
# Gun 1 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum lablari
#   ./dogrula.sh 3      # sadece Modul 3 labi
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
# Egitim GitLab'i disinda bir uzak depoyla deneme yapiliyorsa:
#   GITLAB_HOST=gitlab.com ./dogrula.sh 2
#   GITLAB_HOST=uzak.git   ./dogrula.sh 2     # yerel bare repo ile
GITLAB_HOST="${GITLAB_HOST:-gitlab.egitim.local}"
REGISTRY_HOST="${REGISTRY_HOST:-registry.egitim.local:5050}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0

pass()  { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail()  { printf '[FAIL] %s\n' "$1"; }
bilgi() { printf '[BILGI] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}
g() { git -C "${REPO}" "$@"; }

if [[ ! -d "${REPO}" ]]; then
  echo "[FAIL] ${REPO} yok - Modul 2 labi adim 1 yapilmamis"
  echo "0/1 kontrol gecti"; exit 1
fi

# ------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: deger akisi atolyesi ---"
  bilgi "Bu lab kagit uzerinde yapilir, otomatik dogrulamasi yoktur."
  bilgi "Kontrol: haritada 10+ adim var mi, Bolum 6'daki cumle dolduruldu mu."
fi

# ------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: branch, conflict, merge request ---"

  kontrol "Calisma dizini bir git deposu" \
          "~/ctech-store bir git deposu degil" \
          -- g rev-parse --git-dir

  kontrol "origin uzak deposu ${GITLAB_HOST} adresini gosteriyor" \
          "origin tanimli degil ya da ${GITLAB_HOST}'i gostermiyor" \
          -- bash -c "git -C '${REPO}' remote get-url origin | grep -q '${GITLAB_HOST}'"

  kontrol "main dali uzak depoya itilmis" \
          "origin/main bulunamadi" \
          -- g rev-parse --verify origin/main

  kontrol "Iki ozellik dali olusturulmus" \
          "ozellik/kargo-notu ve ozellik/metrik-notu dallarindan biri eksik" \
          -- bash -c "[ \"\$(git -C '${REPO}' branch -a | grep -c 'ozellik/')\" -ge 2 ]"

  kontrol "Iki surum notu da main dalinda" \
          "SURUM-NOTLARI.md icinde iki not birden yok - conflict cozumu eksik" \
          -- bash -c "git -C '${REPO}' show main:SURUM-NOTLARI.md | grep -q 'Kargo ucreti esigi' \
                   && git -C '${REPO}' show main:SURUM-NOTLARI.md | grep -q 'cache sayaci'"

  kontrol "Dosyada conflict isareti kalmamis" \
          "SURUM-NOTLARI.md icinde <<<<<<< ya da >>>>>>> satiri var" \
          -- bash -c "! git -C '${REPO}' show main:SURUM-NOTLARI.md | grep -qE '^(<<<<<<<|=======|>>>>>>>)'"

  kontrol "main dalinda merge commit var" \
          "merge commit yok - merge request yerine fast-forward yapilmis olabilir" \
          -- bash -c "git -C '${REPO}' log main --merges --oneline | grep -q ."
fi

# ------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: versiyonlama ve bagimlilik ---"

  kontrol "Ilk surum etiketlenmis" \
          "v1.0.0 etiketi yok - Modul 3 adim 1 yapilmamis" \
          -- g rev-parse --verify refs/tags/v1.0.0

  kontrol "Ikinci surum etiketlenmis" \
          "v2.0.0 etiketi yok - surum artisi uygulanmamis" \
          -- g rev-parse --verify refs/tags/v2.0.0

  kontrol "Etiketler uzak depoya itilmis" \
          "Etiketler push edilmemis - 'git push --tags'" \
          -- bash -c "git -C '${REPO}' ls-remote --tags origin 2>/dev/null | grep -q 'refs/tags/v2.0.0'"

  TOPLAM=$((TOPLAM + 1))
  SURUM="$(python3 -c "import json;print(json.load(open('${REPO}/api/package.json'))['version'])" 2>/dev/null)"
  if [[ "${SURUM}" == "2.0.0" ]]; then
    pass "package.json surumu etiketle ayni (${SURUM})"
  else
    fail "package.json surumu '${SURUM:-okunamadi}', etiket v2.0.0 - ikisi ayni olmali"
  fi

  # Modul 3'te istenen uc commit turu de var mi (merge commit'ler haric)
  TOPLAM=$((TOPLAM + 1))
  OZELLIK="$(g log v1.0.0..v2.0.0 --no-merges --pretty='%s' 2>/dev/null | grep -cE '^feat(\([^)]*\))?!?: ' || true)"
  DUZELTME="$(g log v1.0.0..v2.0.0 --no-merges --pretty='%s' 2>/dev/null | grep -cE '^fix(\([^)]*\))?!?: ' || true)"
  if [[ "${OZELLIK}" -ge 1 && "${DUZELTME}" -ge 1 ]]; then
    pass "Conventional Commits kullanilmis (feat: ${OZELLIK}, fix: ${DUZELTME})"
  else
    fail "feat ve fix turunde commit bulunamadi (feat: ${OZELLIK}, fix: ${DUZELTME}) - Modul 3 adim 2 eksik"
  fi

  kontrol "Kirici degisiklik isaretlenmis" \
          "Commit'lerde BREAKING CHANGE ya da '!' isareti yok - MAJOR artisi gerekcesiz kalir" \
          -- bash -c "git -C '${REPO}' log v1.0.0..v2.0.0 --pretty='%B' | grep -qE '^BREAKING CHANGE:|!:'"

  kontrol "Surum onerisi araci depoya alinmis" \
          "araclar/surum-onerisi.sh yok" \
          -- test -x "${REPO}/araclar/surum-onerisi.sh"

  # Arac gercekten calisiyor mu
  TOPLAM=$((TOPLAM + 1))
  if (cd "${REPO}" && ./araclar/surum-onerisi.sh v1.0.0 2>/dev/null | grep -q 'Onerilen'); then
    pass "Surum onerisi araci calisiyor"
  else
    fail "araclar/surum-onerisi.sh calistirilamadi"
  fi

  # Lock dosyasi tutarli mi (npm ci gecer mi)
  TOPLAM=$((TOPLAM + 1))
  if (cd "${REPO}/api" && npm ci --dry-run --no-audit --no-fund >/dev/null 2>&1); then
    pass "package.json ile package-lock.json tutarli (npm ci gecer)"
  else
    fail "package.json ile lock celisiyor - Modul 3 adim 4'teki geri alma yapilmamis"
  fi
fi

# ------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: gelistirme ortami ---"

  kontrol "Docker daemon calisiyor" \
          "Docker yanit vermiyor" \
          -- docker info

  kontrol "Registry TLS'siz kullanima acik" \
          "Docker daemon'da insecure-registries tanimli degil" \
          -- bash -c "[ \"${REGISTRY_HOST}\" != 'registry.egitim.local:5050' ] || docker info 2>/dev/null | grep -q 'registry.egitim.local:5050'"

  kontrol "Registry'ye kimlik dogrulanmis" \
          "${REGISTRY_HOST} icin docker login yapilmamis" \
          -- bash -c "grep -q '${REGISTRY_HOST}' \"\${HOME}/.docker/config.json\" 2>/dev/null"

  kontrol "Bagimliliklar kurulu" \
          "api/node_modules yok - 'npm ci' calistirilmamis" \
          -- test -d "${REPO}/api/node_modules"

  TOPLAM=$((TOPLAM + 1))
  if (cd "${REPO}/api" && npm test >/dev/null 2>&1); then
    pass "Unit testler geciyor"
  else
    fail "npm test basarisiz - once yerelde calistirip ciktiya bakin"
  fi

  # Uygulamayi gercekten ayaga kaldir
  PORT=3999
  (cd "${REPO}/api" && PORT="${PORT}" node src/index.js >/tmp/gun01-api.log 2>&1 &)
  for _ in $(seq 1 20); do
    curl -fsS -m 2 -o /dev/null "http://127.0.0.1:${PORT}/health" 2>/dev/null && break
    sleep 1
  done

  TOPLAM=$((TOPLAM + 1))
  if curl -fsS -m 5 "http://127.0.0.1:${PORT}/health" 2>/dev/null | grep -q '"status":"UP"'; then
    pass "/health uc noktasi UP donuyor"
  else
    fail "/health yanit vermedi - /tmp/gun01-api.log dosyasina bakin"
  fi

  TOPLAM=$((TOPLAM + 1))
  KOD="$(curl -s -m 5 -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}/ready" 2>/dev/null)"
  if [[ "${KOD}" == "503" || "${KOD}" == "200" ]]; then
    pass "/ready anlamli yanit veriyor (HTTP ${KOD})"
  else
    fail "/ready yanit vermedi (HTTP ${KOD:-yok})"
  fi

  TOPLAM=$((TOPLAM + 1))
  BASLIK="$(curl -s -m 5 -D - -o /dev/null -H 'X-Correlation-Id: dogrulama-1' \
            "http://127.0.0.1:${PORT}/api/version" 2>/dev/null | tr -d '\r' \
            | grep -i '^x-correlation-id:' | awk '{print $2}')"
  if [[ "${BASLIK}" == "dogrulama-1" ]]; then
    pass "Correlation id istekten yanita tasiniyor"
  else
    fail "X-Correlation-Id yanitta korunmadi (gelen: ${BASLIK:-yok})"
  fi

  PID="$(lsof -ti ":${PORT}" 2>/dev/null | head -1)"
  [[ -n "${PID}" ]] && kill "${PID}" 2>/dev/null

  for h in 2201 2202; do
    kontrol "Ansible hedefi ${h} portundan SSH kabul ediyor" \
            "localhost:${h} SSH baglantisi kurulamadi - 'docker start ctech-app1 ctech-app2'" \
            -- ssh -i "${HOME}/.ssh/ctech_lab" -o StrictHostKeyChecking=no \
                   -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 \
                   -p "${h}" deploy@127.0.0.1 true
  done
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] && exit 0 || exit 1
