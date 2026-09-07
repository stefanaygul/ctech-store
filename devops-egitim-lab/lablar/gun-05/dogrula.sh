#!/usr/bin/env bash
#
# Gun 5 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum lablari
#   ./dogrula.sh 3      # sadece Modul 3 labi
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

[[ -f "${CI}" ]] || { echo "[FAIL] ${CI} yok - Gun 4 tamamlanmamis"; echo "0/1 kontrol gecti"; exit 1; }

# ------------------------------------------------------------------ Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: test entegrasyonu ---"

  kontrol "Coverage rozeti tanimli" \
          "test:birim job'inda 'coverage:' satiri yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'coverage' in d.get('test:birim', {})
"

  kontrol "Test raporu her durumda toplaniyor" \
          "artifacts.when: always yok - test dustugunde rapor kaybolur" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert (d.get('test:birim', {}).get('artifacts') or {}).get('when') == 'always'
"

  kontrol "junit raporu tanimli" \
          "artifacts.reports.junit yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'junit' in ((d.get('test:birim', {}).get('artifacts') or {}).get('reports') or {})
"

  kontrol "KDV orani geri alinmis" \
          "VAT_RATE hala 0.18 - Gun 5 Modul 1 adim 8'deki geri alma yapilmamis" \
          -- grep -q "VAT_RATE = 0.20" "${REPO}/api/src/domain/pricing.js"

  TOPLAM=$((TOPLAM + 1))
  if (cd "${REPO}/api" && npm test >/dev/null 2>&1); then
    pass "Testlerin tamami geciyor"
  else
    fail "npm test basarisiz - kirilan test geri alinmamis olabilir"
  fi
fi

# ------------------------------------------------------------------ Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: SonarQube ---"

  kontrol "kalite stage'i tanimli" \
          "stages listesinde 'kalite' yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'kalite' in (d.get('stages') or [])
"

  kontrol "SonarQube analiz job'i var" \
          "kalite:sonarqube job'i yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'kalite:sonarqube' in d
"

  kontrol "Tam git gecmisi cekiliyor" \
          "GIT_DEPTH: \"0\" tanimli degil - SonarQube yeni kod hesabi bozulur" \
          -- bash -c "grep -qE 'GIT_DEPTH: *\"?0\"?' '${CI}'"

  kontrol "Sonar sunucu ve token degiskenden geliyor" \
          "SONAR_HOST_URL ya da SONAR_TOKEN kullanilmamis" \
          -- bash -c "grep -q 'SONAR_HOST_URL' '${CI}' && grep -q 'SONAR_TOKEN' '${CI}'"

  kontrol "Coverage raporu Sonar'a veriliyor" \
          "sonar.javascript.lcov.reportPaths verilmemis - coverage yuzde 0 gorunur" \
          -- grep -q "lcov.info" "${CI}"

  kontrol "SonarQube erisilebilir" \
          "SonarQube yanit vermiyor" \
          -- bash -c "curl -fsS -m 10 http://sonar.egitim.local:9000/api/system/status | grep -q '\"status\":\"UP\"'"
fi

# ------------------------------------------------------------------ Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: quality gate ---"

  kontrol "Pipeline kalite kapisini bekliyor" \
          "sonar.qualitygate.wait=true yok - kapi kirmizi olsa da pipeline yesil biter" \
          -- grep -q "qualitygate.wait=true" "${CI}"

  kontrol "Build job'lari kaliteden sonra calisiyor" \
          "build:api job'i kalite:sonarqube job'ini beklemiyor" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
needs = d.get('build:api', {}).get('needs')
stages = d.get('stages') or []
if needs is None:
    assert stages.index('build') > stages.index('kalite')
else:
    adlar = [n if isinstance(n, str) else n.get('job') for n in needs]
    assert 'kalite:sonarqube' in adlar, adlar
"

  kontrol "Kapiyi kiran degisiklik geri alinmis" \
          "api/src/routes/kampanya.js hala duruyor - uygula.sh --geri-al calistirilmamis" \
          -- bash -c "[ ! -f '${REPO}/api/src/routes/kampanya.js' ]"

  kontrol "app.js temiz birakilmis" \
          "app.js icinde kampanya rotasi kayitli ama dosya yok" \
          -- bash -c "! grep -q 'kampanya' '${REPO}/api/src/app.js'"
fi

# ------------------------------------------------------------------ Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: kalite yonetisimi ve artifact akisi ---"

  kontrol "paketle asamasi stages listesinde" \
          "stages listesinde 'paketle' yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'paketle' in (d.get('stages') or [])
"

  kontrol "main dali guncel" \
          "main dalinda degil ya da uzak depoyla senkron degil" \
          -- bash -c "git -C '${REPO}' fetch -q origin main && git -C '${REPO}' rev-parse main >/dev/null"

  TOPLAM=$((TOPLAM + 1))
  DURUM="$(gl "/pipelines?ref=main&per_page=1" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(''); raise SystemExit
print(d[0]['status'] if d else '')" 2>/dev/null)"
  if [[ "${DURUM}" == "success" ]]; then
    pass "main dalindaki son pipeline basarili"
  else
    fail "main pipeline durumu '${DURUM:-okunamadi}' - kalite kapisi dahil pipeline yesil olmali"
  fi

  TOPLAM=$((TOPLAM + 1))
  SONAR_JOB="$(gl "/pipelines?ref=main&per_page=1" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(''); raise SystemExit
print(d[0]['id'] if d else '')" 2>/dev/null)"
  if [[ -n "${SONAR_JOB}" ]]; then
    SONUC="$(gl "/pipelines/${SONAR_JOB}/jobs" 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print(''); raise SystemExit
for j in d:
    if j['name'] == 'kalite:sonarqube':
        print(j['status']); break
else:
    print('yok')" 2>/dev/null)"
    if [[ "${SONUC}" == "success" ]]; then
      pass "kalite:sonarqube job'i son pipeline'da basarili"
    else
      fail "kalite:sonarqube job durumu '${SONUC:-okunamadi}'"
    fi
  else
    fail "Pipeline bilgisi alinamadi - GitLab token'i kontrol edin"
  fi

  kontrol "Paketleme job'u tanimli" \
          "paketle:yayin job'i yok - Modul 4 labi adim 3 yapilmamis" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'paketle:yayin' in d
"

  kontrol "Paket registry'ye yukleniyor" \
          "paketle job'inda package registry yuklemesi yok" \
          -- bash -c "grep -q 'packages/generic' '${CI}'"

  kontrol "Yayin paketi tekrarlanabilir uretiliyor" \
          "tar komutunda --sort ve --mtime yok - ayni girdiden ayni cikti garanti degil" \
          -- bash -c "grep -q -- '--sort=name' '${CI}'"

  kontrol "Kalite benimseme plani yazilmis" \
          "KALITE-PLANI.md yok - Modul 4 labi adim 6 yapilmamis" \
          -- test -f "${REPO}/KALITE-PLANI.md"
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] && exit 0 || exit 1
