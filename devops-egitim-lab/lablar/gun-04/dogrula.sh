#!/usr/bin/env bash
#
# Gun 4 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum lablari
#   ./dogrula.sh 3      # sadece Modul 3 labi
#
# GitLab kontrolleri icin ~/.ctech-gitlab-token ve ~/.ctech-lab-env gerekir
# (Gun 4 Modul 2 adim 7'de olusturulur).
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
CI="${REPO}/.gitlab-ci.yml"
GITLAB="${GITLAB_URL:-http://gitlab.egitim.local}"

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}

TOKEN=""; PROJE=""
[[ -f "${HOME}/.ctech-gitlab-token" ]] && TOKEN="$(cat "${HOME}/.ctech-gitlab-token")"
[[ -f "${HOME}/.ctech-lab-env" ]] && PROJE="$(sed -n 's/^PROJE=//p' "${HOME}/.ctech-lab-env")"
PROJE_ENC="${PROJE//\//%2F}"

gl() {
  [[ -n "${TOKEN}" && -n "${PROJE}" ]] || return 1
  curl -fsS -m 15 -H "PRIVATE-TOKEN: ${TOKEN}" "${GITLAB}/api/v4/projects/${PROJE_ENC}$1"
}

[[ -d "${REPO}" ]] || { echo "[FAIL] ${REPO} yok"; echo "0/1 kontrol gecti"; exit 1; }

# ------------------------------------------------------------------ Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: CI/CD kavramlari ve plan ---"

  kontrol "Pipeline plani yazilmis" \
          "PIPELINE-PLANI.md yok - Modul 1 labi adim 3 yapilmamis" \
          -- test -f "${REPO}/PIPELINE-PLANI.md"

  kontrol "Planda asamalar tablosu doldurulmus" \
          "PIPELINE-PLANI.md icinde 'kur' asamasi gecmiyor - tablo bos birakilmis" \
          -- bash -c "grep -qE '\| *kur *\|' '${REPO}/PIPELINE-PLANI.md'"

  kontrol "Plan git'e eklenmis" \
          "PIPELINE-PLANI.md commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files --error-unmatch PIPELINE-PLANI.md"
fi

# ------------------------------------------------------------------ Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: runner ve ilk pipeline ---"

  kontrol "GitLab token'i kaydedilmis" \
          "~/.ctech-gitlab-token yok - Gun 4 Modul 2 adim 7 yapilmamis" \
          -- test -s "${HOME}/.ctech-gitlab-token"

  kontrol "Proje adi kaydedilmis" \
          "~/.ctech-lab-env yok ya da PROJE satiri eksik" \
          -- bash -c "[ -n '${PROJE}' ]"

  kontrol "Token GitLab API'sinde calisiyor" \
          "Token gecersiz ya da kapsami 'api' degil" \
          -- bash -c "gl() { curl -fsS -m 15 -H 'PRIVATE-TOKEN: ${TOKEN}' '${GITLAB}/api/v4/projects/${PROJE_ENC}'; }; gl"

  TOPLAM=$((TOPLAM + 1))
  RUNNER_SAYISI="$(gl "/runners" 2>/dev/null | python3 -c "import sys,json;print(len(json.load(sys.stdin)))" 2>/dev/null || echo 0)"
  if [[ "${RUNNER_SAYISI}" -ge 1 ]]; then
    pass "Projeye en az bir runner kayitli (${RUNNER_SAYISI} adet)"
  else
    fail "Projeye kayitli runner yok - 'gitlab-runner register' yapilmamis"
  fi

  TOPLAM=$((TOPLAM + 1))
  AKTIF="$(gl "/runners" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(0); raise SystemExit
print(sum(1 for r in d if r.get('online')))" 2>/dev/null || echo 0)"
  if [[ "${AKTIF}" -ge 1 ]]; then
    pass "Runner cevrimici"
  else
    fail "Runner kayitli ama cevrimdisi - 'sudo gitlab-runner status' ile bakin"
  fi

  kontrol ".gitlab-ci.yml olusturulmus" \
          "Depo kokunde .gitlab-ci.yml yok" \
          -- test -f "${CI}"
fi

# ------------------------------------------------------------------ Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: uctan uca pipeline ---"

  kontrol ".gitlab-ci.yml gecerli YAML" \
          ".gitlab-ci.yml ayristirilamiyor - girinti hatasi olabilir" \
          -- python3 -c "import yaml,sys; yaml.safe_load(open('${CI}'))"

  kontrol "Dort stage tanimli" \
          "kur, test, build, yayinla stage'lerinden biri eksik" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
s = set(d.get('stages') or [])
assert {'kur','test','build','yayinla'} <= s, s
"

  kontrol "Test job'i tanimli" \
          "test:birim job'i yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'test:birim' in d
"

  kontrol "Imaj build job'lari tanimli" \
          "build:api ya da build:web job'i yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'build:api' in d and 'build:web' in d
"

  kontrol "Registry adresi degiskenden geliyor" \
          "Registry adresi elle yazilmis - \$CI_REGISTRY_IMAGE kullanin" \
          -- grep -q 'CI_REGISTRY_IMAGE' "${CI}"

  kontrol "junit raporu toplaniyor" \
          "artifacts.reports.junit tanimli degil - Tests sekmesi bos kalir" \
          -- grep -q "junit:" "${CI}"

  TOPLAM=$((TOPLAM + 1))
  DURUM="$(gl "/pipelines?ref=main&per_page=1" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(''); raise SystemExit
print(d[0]['status'] if d else '')" 2>/dev/null)"
  if [[ "${DURUM}" == "success" ]]; then
    pass "main dalindaki son pipeline basarili"
  elif [[ -z "${DURUM}" ]]; then
    fail "Pipeline durumu okunamadi - token ya da proje adi eksik olabilir"
  else
    fail "main dalindaki son pipeline '${DURUM}' - once pipeline'i yesile cevirin"
  fi

  TOPLAM=$((TOPLAM + 1))
  DEPOLAR="$(gl "/registry/repositories" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(''); raise SystemExit
print(' '.join(sorted(r['name'] for r in d)))" 2>/dev/null)"
  if [[ "${DEPOLAR}" == *"api"* && "${DEPOLAR}" == *"web"* ]]; then
    pass "Registry'de api ve web imajlari var"
  else
    fail "Registry'de api/web imajlari yok (bulunan: ${DEPOLAR:-hicbiri}) - build job'lari push etmemis"
  fi
fi

# ------------------------------------------------------------------ Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: bozuk pipeline atolyesi ---"

  kontrol "Calisma agaci temiz (vakalar geri alinmis)" \
          "Commit edilmemis degisiklik var - vaka geri alinmamis olabilir" \
          -- bash -c "[ -z \"\$(git -C '${REPO}' status --porcelain)\" ]"

  kontrol "Vaka 1 kalintisi yok (kaynak kod gecerli)" \
          "api/src/domain/pricing.js ayristirilamiyor - vaka 1 geri alinmamis" \
          -- node --check "${REPO}/api/src/domain/pricing.js"

  kontrol "Vaka 3 kalintisi yok (dogru Node imaji)" \
          ".gitlab-ci.yml icinde node:18 gecuyor - vaka 3 geri alinmamis" \
          -- bash -c "! grep -q 'node:18' '${CI}'"

  kontrol "Vaka 4 kalintisi yok (registry adresi elle yazilmamis)" \
          ".gitlab-ci.yml icinde registry.egitim.internal geciyor - vaka 4 geri alinmamis" \
          -- bash -c "! grep -q 'egitim.internal' '${CI}'"

  kontrol "Vaka 2 kalintisi yok (artifact yolu dogru)" \
          "Artifact yolu 'node_modules/' olarak kalmis - depo kokune gore 'api/node_modules/' olmali" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
job = d.get('kur:bagimliliklar', {})
yollar = (job.get('artifacts') or {}).get('paths') or []
onbellek = (job.get('cache') or {}).get('paths') or []
hepsi = yollar + onbellek
assert not any(p.strip().rstrip('/') == 'node_modules' for p in hepsi), hepsi
"

  TOPLAM=$((TOPLAM + 1))
  SON="$(gl "/pipelines?ref=main&per_page=1" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(''); raise SystemExit
print(d[0]['status'] if d else '')" 2>/dev/null)"
  if [[ "${SON}" == "success" ]]; then
    pass "Atolye sonrasi son pipeline yesil"
  else
    fail "Son pipeline '${SON:-okunamadi}' - ortami temiz birakip pipeline'i yesile cevirin"
  fi
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] && exit 0 || exit 1
