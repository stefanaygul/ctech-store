#!/usr/bin/env bash
#
# Gun 9 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum modulleri
#   ./dogrula.sh 4      # sadece Modul 4
#
# KUBECTL / HELM degiskenleriyle context verilebilir.
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
KONFIG_REPO="${KONFIG_REPO:-${HOME}/${KATILIMCI:-$USER}-ctech-config}"
AD_ALANI="${AD_ALANI:-ctech}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
CI="${REPO}/.gitlab-ci.yml"
K8S="${REPO}/k8s"
KC="${KUBECTL:-kubectl}"

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}
# CI dosyasindaki bir job'in varligini ve alanini kontrol eder.
job_var() { python3 -c "
import yaml, sys
d = yaml.safe_load(open('${CI}'))
sys.exit(0 if '$1' in d else 1)" 2>/dev/null; }

[[ -d "${REPO}" ]] || { echo "[FAIL] ${REPO} yok"; echo "0/1 kontrol gecti"; exit 1; }

# ---------------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: deployment stratejileri ---"

  kontrol "mavi/yesil manifesti yazilmis" \
          "k8s/90-mavi-yesil.yaml yok - Lab 1 adim 6" \
          -- test -f "${K8S}/90-mavi-yesil.yaml"

  # Mavi/yesil label'lari "app: api" ile CAKISMAMALI
  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${K8S}/90-mavi-yesil.yaml" ]] && python3 -c "
import yaml, sys
d = [x for x in yaml.safe_load_all(open('${K8S}/90-mavi-yesil.yaml')) if x]
deps = [x for x in d if x['kind'] == 'Deployment']
if len(deps) < 2: sys.exit(1)
# Hicbiri sadece 'app: api' kullanmamali; Helm pod'lariyla cakisir
for x in deps:
    lbl = x['spec']['selector']['matchLabels']
    if lbl.get('app') == 'api': sys.exit(1)
sys.exit(0)" 2>/dev/null; then
    pass "mavi/yesil label'lari Helm pod'lariyla cakismiyor"
  else
    fail "mavi/yesil Deployment'lari 'app: api' kullaniyor ya da eksik - Service fazlasini toplar"
  fi

  # Iki surum ve tek servis
  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${K8S}/90-mavi-yesil.yaml" ]] && python3 -c "
import yaml, sys
d = [x for x in yaml.safe_load_all(open('${K8S}/90-mavi-yesil.yaml')) if x]
svc = [x for x in d if x['kind'] == 'Service']
sys.exit(0 if len(svc) == 1 and svc[0]['spec'].get('selector', {}).get('surum') else 1)" 2>/dev/null; then
    pass "tek canli servis, selector'unda surum ayrimi var"
  else
    fail "canli servis yok ya da selector'unda 'surum' ayrimi yok - gecis yapilamaz"
  fi

  kontrol "migration notu yazilmis" \
          "k8s/MIGRATION-NOTU.md yok - Lab 1 adim 10" \
          -- test -s "${K8S}/MIGRATION-NOTU.md"

  kontrol "migration notunda uc adimli sira var" \
          "MIGRATION-NOTU.md icinde nullable/NOT NULL sirasi yazilmamis" \
          -- bash -c "grep -qi 'null' '${K8S}/MIGRATION-NOTU.md'"

  # rollout gecmisi gercekten olusmus mu
  TOPLAM=$((TOPLAM + 1))
  API_DEP="$(${KC} -n "${AD_ALANI}" get deploy -l app=api -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
  REV="$(${KC} -n "${AD_ALANI}" get deploy "${API_DEP}" -o jsonpath='{.metadata.annotations.deployment\.kubernetes\.io/revision}' 2>/dev/null)"
  if [[ "${REV:-0}" -ge 2 ]]; then
    pass "api deployment'inda birden fazla revizyon var (${REV}) - rolling update denenmis"
  else
    fail "deployment revizyonu ${REV:-yok} - surum gecisi hic yapilmamis"
  fi

  kontrol "manifestler git'e eklenmis" \
          "90-mavi-yesil.yaml commit edilmemis" \
          -- git -C "${REPO}" ls-files --error-unmatch k8s/90-mavi-yesil.yaml
fi

# ---------------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: GitOps ---"

  kontrol "Argo CD kurulu" \
          "argocd namespace'inde calisan pod yok - Lab 2 adim 2" \
          -- bash -c "${KC} -n argocd get pods --no-headers 2>/dev/null | grep -q Running"

  kontrol "Application CRD'si tanimli" \
          "applications.argoproj.io CRD'si yok - Argo CD kurulumu eksik (--server-side kullandiniz mi)" \
          -- ${KC} get crd applications.argoproj.io

  kontrol "Application nesnesi olusturulmus" \
          "argocd namespace'inde Application yok - Lab 2 adim 4" \
          -- bash -c "${KC} -n argocd get application -o name 2>/dev/null | grep -q application"

  # prune ve selfHeal ACIK olmali - GitOps'un vaadi bunlar
  TOPLAM=$((TOPLAM + 1))
  SP_="$(${KC} -n argocd get application -o jsonpath='{.items[0].spec.syncPolicy.automated}' 2>/dev/null)"
  if printf '%s' "${SP_}" | grep -q '"prune":true' && printf '%s' "${SP_}" | grep -q '"selfHeal":true'; then
    pass "prune ve selfHeal acik"
  else
    fail "syncPolicy.automated: '${SP_:-yok}' - prune ve selfHeal olmadan GitOps yarim kalir"
  fi

  TOPLAM=$((TOPLAM + 1))
  DURUM="$(${KC} -n argocd get application -o jsonpath='{.items[0].status.sync.status}' 2>/dev/null)"
  if [[ "${DURUM}" == "Synced" ]]; then
    pass "Application senkron durumda"
  else
    fail "Application sync durumu '${DURUM:-okunamadi}' - depo erisimi ya da chart hatasi"
  fi

  kontrol "konfigurasyon deposu ayri" \
          "${KONFIG_REPO} yok - Lab 2 adim 3'te ayri depo olusturulmali" \
          -- test -d "${KONFIG_REPO}/uretim"

  kontrol "konfigurasyon deposunda chart var" \
          "uretim/Chart.yaml yok" \
          -- test -f "${KONFIG_REPO}/uretim/Chart.yaml"

  kontrol "sir yonetimi karari yazilmis" \
          "konfigurasyon deposunda sirlarin nasil yonetilecegi yazilmamis - Lab 2 adim 8" \
          -- bash -c "grep -qiE 'sealed|external secret|sops|vault' '${KONFIG_REPO}'/uretim/README.md '${KONFIG_REPO}'/README.md 2>/dev/null"

  kontrol "pipeline'da gitops asamasi var" \
          "stages listesinde 'gitops' yok - Lab 2 adim 9" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'gitops' in (d.get('stages') or [])
"

  # Pipeline artik cluster'a kubectl ile dokunmamali
  TOPLAM=$((TOPLAM + 1))
  if python3 -c "
import yaml, sys
d = yaml.safe_load(open('${CI}'))
job = next((v for k, v in d.items() if isinstance(v, dict) and v.get('stage') == 'gitops'), None)
if not job: sys.exit(1)
s = ' '.join(job.get('script') or [])
# Konfig deposuna commit atmali, cluster'a kubectl apply YAPMAMALI
sys.exit(0 if ('git push' in s or 'git commit' in s) and 'kubectl apply' not in s else 1)" 2>/dev/null; then
    pass "gitops job'i cluster'a degil depoya yaziyor"
  else
    fail "gitops job'i depoya commit atmiyor ya da hala kubectl apply kullaniyor"
  fi
fi

# ---------------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: DevSecOps katmanlari ---"

  HARITA="${REPO}/GUVENLIK-HARITASI.md"

  kontrol "guvenlik haritasi yazilmis" \
          "GUVENLIK-HARITASI.md yok - Lab 3 adim 1" \
          -- test -s "${HARITA}"

  # Alti katmanin tamami islenmis mi
  TOPLAM=$((TOPLAM + 1))
  EKSIK=""
  for k in gitleaks SAST Trivy IaC DAST; do
    grep -qi "${k}" "${HARITA}" 2>/dev/null || EKSIK="${EKSIK} ${k}"
  done
  if [[ -z "${EKSIK}" ]]; then
    pass "katman haritasinda butun tarama turleri islenmis"
  else
    fail "haritada eksik katman(lar):${EKSIK}"
  fi

  kontrol "STRIDE tehdit modeli doldurulmus" \
          "haritada STRIDE tablosu yok - Lab 3 adim 2" \
          -- bash -c "grep -qi 'STRIDE' '${HARITA}' && grep -qiE 'poofing' '${HARITA}' && grep -qiE 'levation' '${HARITA}'"

  kontrol "OWASP eslemesi yapilmis" \
          "haritada OWASP kategorileri yok - Lab 3 adim 3" \
          -- bash -c "grep -qiE 'A0[1-9]|OWASP' '${HARITA}'"

  # Bulgu politikasi: dort siddet seviyesi de tanimli mi
  TOPLAM=$((TOPLAM + 1))
  SEV=0
  for s in CRITICAL HIGH MEDIUM LOW; do
    grep -q "${s}" "${HARITA}" 2>/dev/null && SEV=$((SEV + 1))
  done
  if [[ "${SEV}" -eq 4 ]]; then
    pass "bulgu politikasinda dort siddet seviyesi de tanimli"
  else
    fail "bulgu politikasinda ${SEV}/4 siddet seviyesi var - Lab 3 adim 4"
  fi

  kontrol "istisna kurallari yazilmis" \
          "haritada gerekce/sahip/tarih kurali yok - gerekcesiz istisna kapisi acik kalir" \
          -- bash -c "grep -qiE 'gerek[cç]e' '${HARITA}' && grep -qiE 'sahip|sorumlu' '${HARITA}'"

  kontrol "pipeline sira gerekcesi yazilmis" \
          "haritada kontrollerin sirasi ve gerekcesi yok - Lab 3 adim 5" \
          -- bash -c "grep -qiE 's[iı]ra' '${HARITA}'"

  kontrol "harita git'e eklenmis" \
          "GUVENLIK-HARITASI.md commit edilmemis" \
          -- git -C "${REPO}" ls-files --error-unmatch GUVENLIK-HARITASI.md
fi

# ---------------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: guvenlik kontrolleri ---"

  kontrol "guvenlik asamasi tanimli" \
          "stages listesinde 'guvenlik' yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'guvenlik' in (d.get('stages') or [])
"

  # Guvenlik build'den ONCE gelmeli
  TOPLAM=$((TOPLAM + 1))
  if python3 -c "
import yaml, sys
s = yaml.safe_load(open('${CI}'))['stages']
sys.exit(0 if 'guvenlik' in s and 'build' in s and s.index('guvenlik') < s.index('build') else 1)" 2>/dev/null; then
    pass "guvenlik asamasi build'den once"
  else
    fail "guvenlik build'den sonra - reddedilecek imaj bosuna uretiliyor"
  fi

  kontrol "sir taramasi job'i var" \
          "gitleaks job'i yok - Lab 4 adim 1" \
          -- bash -c "grep -qi 'gitleaks' '${CI}'"

  kontrol "sir taramasi tum gecmisi tariyor" \
          "GIT_DEPTH: \"0\" yok - sig klonda gecmisteki sir gorulmez" \
          -- bash -c "grep -q 'GIT_DEPTH' '${CI}'"

  # Sir gercekten koddan cikmis mi
  kontrol "odeme anahtari koddan cikarilmis" \
          "GUVENLIK: api/src/config.js icinde hala gomulu anahtar var - Lab 4 adim 2" \
          -- bash -c "! grep -qE \"PAYMENT_API_KEY *(\\|\\||=) *'[A-Za-z0-9_]{8,}\" '${REPO}/api/src/config.js'"

  kontrol "bagimlilik taramasi job'i var" \
          "trivy fs job'i yok - Lab 4 adim 3" \
          -- bash -c "grep -qE 'trivy +fs' '${CI}'"

  # lodash gercekten yukseltilmis mi
  TOPLAM=$((TOPLAM + 1))
  LODASH="$(python3 -c "
import json
d = json.load(open('${REPO}/api/package.json'))
print((d.get('dependencies') or {}).get('lodash', ''))" 2>/dev/null)"
  if printf '%s' "${LODASH}" | grep -qE '4\.17\.(2[1-9]|[3-9][0-9])|\^4\.17\.21'; then
    pass "lodash guvenli surume yukseltilmis (${LODASH})"
  else
    fail "lodash surumu '${LODASH:-okunamadi}' - CVE'li surum duruyor, Lab 4 adim 4"
  fi

  kontrol "imaj taramasi job'i var" \
          "trivy image job'i yok - Lab 4 adim 6" \
          -- bash -c "grep -qE 'trivy +image' '${CI}'"

  kontrol "IaC taramasi job'i var" \
          "trivy config job'i yok - manifestler taranmiyor, Lab 4 adim 7" \
          -- bash -c "grep -qE 'trivy +config' '${CI}'"

  kontrol "SBOM uretiliyor" \
          "cyclonedx/spdx SBOM uretimi yok - Lab 4 adim 8" \
          -- bash -c "grep -qiE 'cyclonedx|spdx' '${CI}'"

  kontrol "DAST job'i var" \
          "dinamik tarama yok - Lab 4 adim 11" \
          -- bash -c "grep -qiE 'zap|dast' '${CI}'"

  # SQL injection gercekten duzeltilmis mi
  TOPLAM=$((TOPLAM + 1))
  if grep -qE '\$1' "${REPO}/api/src/routes/products.js" 2>/dev/null \
     && ! grep -qE 'ILIKE .%\$\{' "${REPO}/api/src/routes/products.js" 2>/dev/null; then
    pass "arama sorgusu parametreli hale getirilmis"
  else
    fail "GUVENLIK: products.js arama sorgusu hala string birlestirme kullaniyor - Lab 4 adim 10"
  fi

  # .trivyignore gerekcesiz satir icermemeli
  TOPLAM=$((TOPLAM + 1))
  TI="${REPO}/.trivyignore"
  if [[ -f "${TI}" ]]; then
    KURAL="$(grep -cE '^[A-Z]+-[0-9A-Za-z-]+' "${TI}" 2>/dev/null)"
    GEREKCE="$(grep -ciE '^# *(gerek[cç]e|etki|sahip|g[oö]zden)' "${TI}" 2>/dev/null)"
    if [[ "${KURAL}" -eq 0 || "${GEREKCE}" -ge "${KURAL}" ]]; then
      pass ".trivyignore icindeki her istisnanin gerekcesi yazili (${KURAL} istisna, ${GEREKCE} gerekce satiri)"
    else
      fail ".trivyignore icinde ${KURAL} istisna var ama yalnizca ${GEREKCE} gerekce satiri - gerekcesiz istisna yasak"
    fi
  else
    pass ".trivyignore yok - hicbir bulgu istisnaya alinmamis"
  fi

  kontrol "hata ayiklama uc noktalari kapali" \
          "ENABLE_DEBUG_ENDPOINTS true - DAST bunu bulur" \
          -- bash -c "! ${KC} -n ${AD_ALANI} get configmap -o yaml 2>/dev/null | grep -q 'ENABLE_DEBUG_ENDPOINTS: \"true\"'"

  # Gun sonu cikti
  kontrol "gun sonu: uygulama calisiyor" \
          "uygulamaya erisilemiyor" \
          -- bash -c "curl -sf --max-time 10 -o /dev/null http://localhost:30080/"
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] || exit 1
