#!/usr/bin/env bash
#
# Gun 8 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum modulleri
#   ./dogrula.sh 2      # sadece Modul 2
#
# KUBECTL degiskeniyle context verilebilir:
#   KUBECTL="kubectl --context kind-ctech-lab" ./dogrula.sh
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
AD_ALANI="${AD_ALANI:-ctech}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
K8S="${REPO}/k8s"
KC="${KUBECTL:-kubectl}"
# Helm de ayni cluster'a bakmali; egitmen context verirse ikisi de kullanir.
HELM="${HELM:-helm}"

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}

# Modul 4'ten sonra nesneler Helm release adiyla onlenir (ctech-api gibi).
# Bu yuzden adi sabit varsaymak yerine label ile buluyoruz.
deploy_bul() {
  local uygulama="$1" ad
  ad="$(${KC} -n "${AD_ALANI}" get deploy -l "app=${uygulama}" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
  [[ -z "${ad}" ]] && ad="$(${KC} -n "${AD_ALANI}" get deploy -o name 2>/dev/null | grep -E "/(.*-)?${uygulama}$" | head -1 | cut -d/ -f2)"
  printf '%s' "${ad}"
}

${KC} version --client >/dev/null 2>&1 || { echo "[FAIL] kubectl yok"; echo "0/1 kontrol gecti"; exit 1; }
API="$(deploy_bul api)"

# ---------------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: konfigurasyon, secret ve saglik kontrolu ---"

  kontrol "ConfigMap olusturulmus" \
          "api ayarlari icin ConfigMap yok - Lab 1 adim 1" \
          -- bash -c "${KC} -n ${AD_ALANI} get configmap -o name 2>/dev/null | grep -qE 'ayar|config'"

  kontrol "Secret olusturulmus" \
          "api sirlari icin Secret yok - Lab 1 adim 1" \
          -- bash -c "${KC} -n ${AD_ALANI} get secret -o name 2>/dev/null | grep -qE 'gizli|secret'"

  # Ayarlar manifeste gomulu kalmamis olmali
  TOPLAM=$((TOPLAM + 1))
  if [[ -n "${API}" ]] && ${KC} -n "${AD_ALANI}" get deploy "${API}" -o json 2>/dev/null \
       | python3 -c "
import sys, json
d = json.load(sys.stdin)
c = d['spec']['template']['spec']['containers'][0]
sys.exit(0 if c.get('envFrom') else 1)"; then
    pass "api ayarlarini envFrom ile aliyor"
  else
    fail "api hala manifeste gomulu env kullaniyor - Lab 1 adim 2"
  fi

  # Uc probe da tanimli mi
  for p in startupProbe readinessProbe livenessProbe; do
    TOPLAM=$((TOPLAM + 1))
    if [[ -n "${API}" ]] && [[ -n "$(${KC} -n "${AD_ALANI}" get deploy "${API}" \
         -o jsonpath="{.spec.template.spec.containers[0].${p}}" 2>/dev/null)" ]]; then
      pass "${p} tanimli"
    else
      fail "${p} yok - Lab 1 adim 3"
    fi
  done

  # En kritik kontrol: liveness bagimliliga BAKMAMALI
  TOPLAM=$((TOPLAM + 1))
  LPATH="$(${KC} -n "${AD_ALANI}" get deploy "${API}" -o jsonpath='{.spec.template.spec.containers[0].livenessProbe.httpGet.path}' 2>/dev/null)"
  RPATH="$(${KC} -n "${AD_ALANI}" get deploy "${API}" -o jsonpath='{.spec.template.spec.containers[0].readinessProbe.httpGet.path}' 2>/dev/null)"
  if [[ "${LPATH}" == "/health" && "${RPATH}" == "/ready" ]]; then
    pass "liveness /health, readiness /ready - bagimlilik arizasi pod oldurmez"
  else
    fail "liveness='${LPATH}' readiness='${RPATH}' - liveness /health olmali, yoksa DB dusunce tum pod'lar yeniden baslar"
  fi

  # Duzgun kapanis
  TOPLAM=$((TOPLAM + 1))
  PRESTOP="$(${KC} -n "${AD_ALANI}" get deploy "${API}" -o jsonpath='{.spec.template.spec.containers[0].lifecycle.preStop}' 2>/dev/null)"
  if [[ -n "${PRESTOP}" ]]; then
    pass "preStop tanimli - kapanista istek dusurulmez"
  else
    fail "preStop yok - Lab 1 adim 8"
  fi

  # Asil kanit: uygulama gercekten saglikli
  TOPLAM=$((TOPLAM + 1))
  HAZIR="$(${KC} -n "${AD_ALANI}" get deploy "${API}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
  if [[ "${HAZIR:-0}" -ge 1 ]]; then
    pass "api probe'lardan geciyor (${HAZIR} hazir replica)"
  else
    fail "hicbir api replica'si hazir degil - readiness gecmiyor"
  fi
fi

# ---------------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: kaynak yonetimi ve storage ---"

  # Kaynak tanimlari
  TOPLAM=$((TOPLAM + 1))
  if [[ -n "${API}" ]] && ${KC} -n "${AD_ALANI}" get deploy "${API}" -o json 2>/dev/null \
       | python3 -c "
import sys, json
r = json.load(sys.stdin)['spec']['template']['spec']['containers'][0].get('resources') or {}
sys.exit(0 if r.get('requests') and r.get('limits') else 1)"; then
    pass "api'de requests ve limits tanimli"
  else
    fail "api'de kaynak tanimi eksik - HPA calisamaz, QoS BestEffort olur"
  fi

  # Hicbir pod BestEffort olmamali
  TOPLAM=$((TOPLAM + 1))
  BE="$(${KC} -n "${AD_ALANI}" get pods -o jsonpath='{range .items[*]}{.status.qosClass}{"\n"}{end}' 2>/dev/null | grep -c BestEffort)"
  if [[ "${BE}" -eq 0 ]]; then
    pass "hicbir pod BestEffort degil"
  else
    fail "${BE} pod BestEffort - kaynak baskisinda ilk bunlar oldurulur"
  fi

  kontrol "LimitRange tanimli" \
          "LimitRange yok - kaynak yazmayi unutan pod BestEffort olur, Lab 2 adim 4" \
          -- bash -c "${KC} -n ${AD_ALANI} get limitrange -o name 2>/dev/null | grep -q limitrange"

  kontrol "ResourceQuota tanimli" \
          "ResourceQuota yok - namespace butcesi sinirsiz, Lab 2 adim 4" \
          -- bash -c "${KC} -n ${AD_ALANI} get resourcequota -o name 2>/dev/null | grep -q resourcequota"

  # PVC
  TOPLAM=$((TOPLAM + 1))
  PVCD="$(${KC} -n "${AD_ALANI}" get pvc -o jsonpath='{.items[0].status.phase}' 2>/dev/null)"
  if [[ "${PVCD}" == "Bound" ]]; then
    pass "kalici disk baglandi (PVC Bound)"
  else
    fail "PVC durumu '${PVCD:-yok}' - Lab 2 adim 6"
  fi

  # Postgres gercekten PVC kullaniyor mu, emptyDir degil
  TOPLAM=$((TOPLAM + 1))
  PG="$(deploy_bul postgres)"
  if [[ -n "${PG}" ]] && ${KC} -n "${AD_ALANI}" get deploy "${PG}" -o json 2>/dev/null \
       | python3 -c "
import sys, json
v = json.load(sys.stdin)['spec']['template']['spec'].get('volumes') or []
sys.exit(0 if any('persistentVolumeClaim' in x for x in v) else 1)"; then
    pass "postgres verisi PVC uzerinde"
  else
    fail "postgres hala emptyDir kullaniyor - pod silinince veri gider"
  fi

  # Veri gercekten kalici mi: yaz, pod'u sil, oku.
  # Sorgular postgres pod'unun ICINDEN calisir; boylece Modul 3'teki
  # ag politikasi bu kontrolu etkilemez.
  TOPLAM=$((TOPLAM + 1))
  ANAHTAR="kalicilik-$$"
  PGPOD="$(${KC} -n "${AD_ALANI}" get pod -l app=postgres -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
  if [[ -n "${PGPOD}" ]] && ${KC} -n "${AD_ALANI}" exec "${PGPOD}" -- \
       psql -U ctech -d ctech -c "insert into products (name, price, stock) values ('${ANAHTAR}', 1, 1)" >/dev/null 2>&1; then
    ${KC} -n "${AD_ALANI}" delete pod "${PGPOD}" --wait=true >/dev/null 2>&1
    ${KC} -n "${AD_ALANI}" wait --for=condition=ready pod -l app=postgres --timeout=180s >/dev/null 2>&1
    YENIPOD="$(${KC} -n "${AD_ALANI}" get pod -l app=postgres -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
    SONUC="$(${KC} -n "${AD_ALANI}" exec "${YENIPOD}" -- \
      psql -U ctech -d ctech -tAc "select name from products where name='${ANAHTAR}'" 2>/dev/null)"
    if printf '%s' "${SONUC}" | grep -q "${ANAHTAR}"; then
      pass "veri pod silindikten sonra da duruyor"
    else
      fail "veri kayboldu - PVC gercekte kullanilmiyor olabilir"
    fi
  else
    fail "veri tabanina yazilamadi - postgres pod'u ayakta mi"
  fi

  kontrol "HPA tanimli" \
          "HorizontalPodAutoscaler yok - Lab 2 adim 8" \
          -- bash -c "${KC} -n ${AD_ALANI} get hpa -o name 2>/dev/null | grep -q horizontalpodautoscaler"

  # HPA gercekten metrik okuyabiliyor mu
  TOPLAM=$((TOPLAM + 1))
  HPAM="$(${KC} -n "${AD_ALANI}" get hpa -o jsonpath='{.items[0].status.currentMetrics[0].resource.current.averageUtilization}' 2>/dev/null)"
  if [[ -n "${HPAM}" ]]; then
    pass "HPA metrik okuyabiliyor (mevcut: %${HPAM})"
  else
    fail "HPA metrik okuyamiyor - metrics-server yok ya da requests tanimsiz"
  fi

  kontrol "hata ayiklama uc noktalari kapali" \
          "ENABLE_DEBUG_ENDPOINTS hala true - uretimde acik kalmamali, Lab 2 adim 10" \
          -- bash -c "! ${KC} -n ${AD_ALANI} get configmap -o yaml 2>/dev/null | grep -q 'ENABLE_DEBUG_ENDPOINTS: \"true\"'"
fi

# ---------------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: yetkilendirme ve izolasyon ---"

  kontrol "salt okunur servis hesabi var" \
          "ctech-okuyucu ServiceAccount'u yok - Lab 3 adim 1" \
          -- ${KC} -n "${AD_ALANI}" get serviceaccount ctech-okuyucu

  SA="system:serviceaccount:${AD_ALANI}:ctech-okuyucu"
  kontrol "okuyucu pod'lari gorebiliyor" \
          "ctech-okuyucu 'get pods' yapamiyor - Role eksik" \
          -- ${KC} auth can-i get pods --as="${SA}" -n "${AD_ALANI}"

  kontrol "okuyucu pod silemiyor" \
          "GUVENLIK: ctech-okuyucu pod silebiliyor - Role cok genis" \
          -- bash -c "[[ \"\$(${KC} auth can-i delete pods --as='${SA}' -n ${AD_ALANI} 2>/dev/null)\" == 'no' ]]"

  kontrol "okuyucu secret okuyamiyor" \
          "GUVENLIK: ctech-okuyucu secret okuyabiliyor - Modul 1'de 'Secret'i RBAC korur' demistik" \
          -- bash -c "[[ \"\$(${KC} auth can-i get secrets --as='${SA}' -n ${AD_ALANI} 2>/dev/null)\" == 'no' ]]"

  kontrol "okuyucu baska namespace'i goremiyor" \
          "GUVENLIK: Role namespace disina tasmis - ClusterRole kullanilmis olabilir" \
          -- bash -c "[[ \"\$(${KC} auth can-i get pods --as='${SA}' -n kube-system 2>/dev/null)\" == 'no' ]]"

  DSA="system:serviceaccount:${AD_ALANI}:ctech-dagitici"
  kontrol "dagitim hesabi var" \
          "ctech-dagitici ServiceAccount'u yok - Lab 3 adim 3" \
          -- ${KC} -n "${AD_ALANI}" get serviceaccount ctech-dagitici

  kontrol "dagitici deployment guncelleyebiliyor" \
          "ctech-dagitici 'patch deployments' yapamiyor - pipeline deploy edemez" \
          -- ${KC} auth can-i patch deployments --as="${DSA}" -n "${AD_ALANI}"

  kontrol "dagitici deployment silemiyor" \
          "GUVENLIK: ctech-dagitici silme yetkisine sahip - en az yetki ilkesi ihlal" \
          -- bash -c "[[ \"\$(${KC} auth can-i delete deployments --as='${DSA}' -n ${AD_ALANI} 2>/dev/null)\" == 'no' ]]"

  kontrol "dagitici secret okuyamiyor" \
          "GUVENLIK: pipeline hesabi secret okuyabiliyor" \
          -- bash -c "[[ \"\$(${KC} auth can-i get secrets --as='${DSA}' -n ${AD_ALANI} 2>/dev/null)\" == 'no' ]]"

  # NetworkPolicy: once varsayilan kapali olmali
  TOPLAM=$((TOPLAM + 1))
  if ${KC} -n "${AD_ALANI}" get netpol -o json 2>/dev/null | python3 -c "
import sys, json
d = json.load(sys.stdin)
# podSelector: {} olan, yani her pod'a uygulanan bir politika var mi
sys.exit(0 if any(not (i['spec'].get('podSelector') or {}) for i in d.get('items', [])) else 1)"; then
    pass "varsayilan kapali politika tanimli"
  else
    fail "podSelector: {} olan deny-all politikasi yok - diger politikalar ise yaramaz"
  fi

  # Asil kanit: izolasyon gercekten uygulaniyor mu
  TOPLAM=$((TOPLAM + 1))
  SONUC="$(${KC} -n "${AD_ALANI}" run izolasyon-$$ --rm -i --restart=Never --image=busybox:1.36 --quiet \
    --labels='app=yabanci-dogrulama' -- \
    sh -c 'nc -z -w 3 redis 6379 && echo ACIK || echo KAPALI' 2>/dev/null)"
  if printf '%s' "${SONUC}" | grep -q KAPALI; then
    pass "yetkisiz pod redis'e erisemiyor (politika gercekten uygulaniyor)"
  elif printf '%s' "${SONUC}" | grep -q ACIK; then
    fail "yetkisiz pod redis'e erisebiliyor - CNI politikayi uygulamiyor ya da kural eksik"
  else
    fail "izolasyon testi calistirilamadi - '${SONUC}'"
  fi

  # Uygulama hala calisiyor olmali
  kontrol "izolasyona ragmen uygulama calisiyor" \
          "politika uygulamayi da kesti - acilmasi gereken yollar eksik" \
          -- bash -c "curl -sf --max-time 10 -o /dev/null http://localhost:30080/"
fi

# ---------------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: Helm ile paketleme ---"

  CHART="${REPO}/helm/ctech-store"

  kontrol "chart dizini var" \
          "helm/ctech-store yok - Lab 4 adim 2" \
          -- test -f "${CHART}/Chart.yaml"

  kontrol "values.yaml yazilmis" \
          "values.yaml yok - degerler sablondan ayrilmamis" \
          -- test -s "${CHART}/values.yaml"

  kontrol "sablonlar yazilmis" \
          "templates/ altinda sablon yok - Lab 4 adim 5" \
          -- bash -c "ls '${CHART}'/templates/*.yaml >/dev/null 2>&1"

  kontrol "chart lint'ten geciyor" \
          "helm lint basarisiz" \
          -- ${HELM} lint "${CHART}"

  # Render edilen cikti gecerli Kubernetes nesnesi mi
  kontrol "sablonlar gecerli Kubernetes nesnesi uretiyor" \
          "helm template ciktisi kubectl tarafindan reddedildi" \
          -- bash -c "${HELM} template dogrulama '${CHART}' | ${KC} apply --dry-run=client -f - >/dev/null"

  # Nesne adlari release adiyla onlenmis mi (ayni namespace'e iki kurulum)
  TOPLAM=$((TOPLAM + 1))
  if ${HELM} template r1 "${CHART}" 2>/dev/null | grep -qE '^  name: r1-'; then
    pass "nesne adlari release adiyla onleniyor"
  else
    fail "nesne adlari sabit - ayni namespace'e ikinci release kurulamaz, Lab 4 adim 5"
  fi

  # Kosullu blok kullanilmis mi
  TOPLAM=$((TOPLAM + 1))
  A="$(${HELM} template r "${CHART}" --set postgres.etkin=true 2>/dev/null | grep -c 'kind: Deployment')"
  B="$(${HELM} template r "${CHART}" --set postgres.etkin=false 2>/dev/null | grep -c 'kind: Deployment')"
  if [[ -n "${A}" && -n "${B}" && "${A}" -gt "${B}" ]]; then
    pass "kosullu bloklar calisiyor (postgres.etkin=false ile ${A} yerine ${B} Deployment)"
  else
    fail "postgres.etkin degeri ciktiyi degistirmiyor - {{ if }} kullanilmamis"
  fi

  # Gercekten kurulu mu
  TOPLAM=$((TOPLAM + 1))
  if ${HELM} list -n "${AD_ALANI}" 2>/dev/null | grep -q ctech-store; then
    pass "chart cluster'a kurulmus"
  else
    fail "helm list bu namespace'te ctech-store release'i gormuyor - Lab 4 adim 8"
  fi

  kontrol "paket .gitignore icinde" \
          "helm/*.tgz git'e giriyor - uretilen paket depoya konmaz" \
          -- bash -c "! git -C '${REPO}' ls-files 2>/dev/null | grep -q 'helm/.*\.tgz'"

  kontrol "chart git'e eklenmis" \
          "helm/ commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files helm/ 2>/dev/null | grep -q Chart.yaml"

  # Gun sonu cikti
  kontrol "gun sonu: uygulama Helm ile calisiyor ve erisilebilir" \
          "uygulamaya erisilemiyor - gun sonu ciktisi saglanmamis" \
          -- bash -c "curl -sf --max-time 10 -o /dev/null http://localhost:30080/"
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] || exit 1
