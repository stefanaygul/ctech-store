#!/usr/bin/env bash
#
# Gun 10 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum modulleri
#   ./dogrula.sh 3      # sadece Modul 3
#
# KUBECTL degiskeniyle context verilebilir.
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
AD_ALANI="${AD_ALANI:-ctech}"
IZLEME="${IZLEME:-izleme}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
KC="${KUBECTL:-kubectl}"

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}

# Loki ve Prometheus'a kume ICINDEN sorar; port-forward gerekmez.
loki() {
  ${KC} -n "${IZLEME}" run loki-sorgu-$$ --rm -i --restart=Never --quiet \
    --image=curlimages/curl:8.11.1 -- \
    curl -s -G --max-time 20 "http://loki:3100$1" --data-urlencode "query=$2" --data-urlencode "limit=${3:-5}" 2>/dev/null
}
prom() {
  ${KC} -n "${IZLEME}" run prom-sorgu-$$ --rm -i --restart=Never --quiet \
    --image=curlimages/curl:8.11.1 -- \
    curl -s -G --max-time 20 "http://prometheus:9090$1" --data-urlencode "query=$2" 2>/dev/null
}

${KC} version --client >/dev/null 2>&1 || { echo "[FAIL] kubectl yok"; echo "0/1 kontrol gecti"; exit 1; }

# ---------------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: log toplama ---"

  kontrol "izleme namespace'i var" \
          "${IZLEME} namespace'i yok - Lab 1 adim 2" \
          -- ${KC} get namespace "${IZLEME}"

  kontrol "Loki calisiyor" \
          "loki deployment'i hazir degil - Lab 1 adim 3" \
          -- bash -c "[[ \"\$(${KC} -n ${IZLEME} get deploy loki -o jsonpath='{.status.readyReplicas}' 2>/dev/null)\" -ge 1 ]]"

  # Promtail DaemonSet olmali, Deployment degil
  TOPLAM=$((TOPLAM + 1))
  DS="$(${KC} -n "${IZLEME}" get daemonset promtail -o jsonpath='{.status.numberReady}' 2>/dev/null)"
  DUGUM="$(${KC} get nodes --no-headers 2>/dev/null | wc -l | tr -d ' ')"
  if [[ -n "${DS}" && "${DS}" -ge 1 && "${DS}" -eq "${DUGUM}" ]]; then
    pass "promtail her dugumde calisiyor (${DS}/${DUGUM})"
  else
    fail "promtail ${DS:-0}/${DUGUM} dugumde - DaemonSet olarak calismiyor olabilir"
  fi

  # Asil kanit: Loki'de gercekten stream var mi
  TOPLAM=$((TOPLAM + 1))
  SONUC="$(loki "/loki/api/v1/query_range" "{namespace=\"${AD_ALANI}\",app=\"api\"}" 5)"
  if printf '%s' "${SONUC}" | grep -q '"values"'; then
    pass "uygulama loglari Loki'ye akiyor"
  else
    fail "Loki'de ${AD_ALANI}/api stream'i yok - promtail relabel_configs kontrol edin"
  fi

  # Kardinalite: correlation_id LABEL OLMAMALI
  TOPLAM=$((TOPLAM + 1))
  ETIKETLER="$(${KC} -n "${IZLEME}" run label-sorgu-$$ --rm -i --restart=Never --quiet \
      --image=curlimages/curl:8.11.1 -- curl -s --max-time 20 http://loki:3100/loki/api/v1/labels 2>/dev/null)"
  if printf '%s' "${ETIKETLER}" | grep -q 'correlation_id'; then
    fail "KARDINALITE: correlation_id label olarak tanimli - her istek yeni stream acar, Loki cokertir"
  elif printf '%s' "${ETIKETLER}" | grep -q '"app"'; then
    pass "label kumesi dusuk kardinaliteli (correlation_id label degil)"
  else
    fail "Loki label listesi okunamadi"
  fi

  # level ve component label olarak cikarilmis mi
  TOPLAM=$((TOPLAM + 1))
  if printf '%s' "${ETIKETLER}" | grep -q '"level"' && printf '%s' "${ETIKETLER}" | grep -q '"component"'; then
    pass "level ve component JSON'dan label'a cikarilmis"
  else
    fail "level/component label yok - pipeline_stages icindeki json ve labels bloklari eksik"
  fi

  # Log tabanli metrik uretilebiliyor mu
  TOPLAM=$((TOPLAM + 1))
  METRIK="$(loki "/loki/api/v1/query" "sum(count_over_time({namespace=\"${AD_ALANI}\"}[5m]))" 1)"
  if printf '%s' "${METRIK}" | grep -q '"value"'; then
    pass "loglardan metrik uretilebiliyor (count_over_time)"
  else
    fail "log tabanli metrik sorgusu sonuc dondurmedi"
  fi

  kontrol "retention tanimlanmis" \
          "loki yapilandirmasinda retention yok - disk dolunca karari disk verir" \
          -- bash -c "${KC} -n ${IZLEME} get configmap -o yaml 2>/dev/null | grep -qE 'retention_period|retention_enabled'"

  kontrol "observability notu yazilmis" \
          "OBSERVABILITY-NOTU.md yok - Lab 1 adim 9" \
          -- test -s "${REPO}/OBSERVABILITY-NOTU.md"

  kontrol "loglama manifestleri git'e eklenmis" \
          "loglama/ commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files loglama/ 2>/dev/null | grep -q yaml"
fi

# ---------------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: olay senaryosu ---"

  OLAY="${REPO}/OLAY-CTECH-3391.md"

  kontrol "olay bulgusu yazilmis" \
          "OLAY-CTECH-3391.md yok - Lab 2 beklenen cikti" \
          -- test -s "${OLAY}"

  # Bes basligin tamami doldurulmus mu
  TOPLAM=$((TOPLAM + 1))
  EKSIK=""
  for b in "Belirti" "Etki" "neden" "Kan" "z[uü]m"; do
    grep -qiE "${b}" "${OLAY}" 2>/dev/null || EKSIK="${EKSIK} ${b}"
  done
  if [[ -z "${EKSIK}" ]]; then
    pass "bulguda bes baslik da doldurulmus"
  else
    fail "bulguda eksik baslik(lar):${EKSIK}"
  fi

  # Kanit bolumunde gercek bir log satiri olmali
  TOPLAM=$((TOPLAM + 1))
  if grep -qE 'correlation_id|"level"' "${OLAY}" 2>/dev/null; then
    pass "kanit bolumunde gercek log satiri var"
  else
    fail "kanitta log satiri yok - 'olcun, tahmin etmeyin' kurali"
  fi

  # Kok neden cache/redis'i isaret etmeli, veri tabanini degil
  TOPLAM=$((TOPLAM + 1))
  if grep -qiE 'redis|cache' "${OLAY}" 2>/dev/null; then
    pass "kok neden cache katmanini isaret ediyor"
  else
    fail "kok nedende redis/cache gecmiyor - yanlis bilesen suclanmis olabilir"
  fi

  kontrol "olay senaryosu durdurulmus" \
          "CHAOS_REDIS_TIMEOUT_PCT hala acik - durdur.sh calistirilmali" \
          -- bash -c "! ${KC} -n ${AD_ALANI} get configmap -o yaml 2>/dev/null | grep -qE 'CHAOS_REDIS_TIMEOUT_PCT: \"[1-9]'"

  kontrol "olay trafigi temizlenmis" \
          "olay-trafik deployment'i duruyor" \
          -- bash -c "! ${KC} -n ${AD_ALANI} get deploy olay-trafik >/dev/null 2>&1"

  kontrol "bulgu git'e eklenmis" \
          "OLAY-CTECH-3391.md commit edilmemis" \
          -- git -C "${REPO}" ls-files --error-unmatch OLAY-CTECH-3391.md
fi

# ---------------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: metrikler ve Prometheus ---"

  kontrol "Prometheus calisiyor" \
          "prometheus deployment'i hazir degil - Lab 3 adim 1" \
          -- bash -c "[[ \"\$(${KC} -n ${IZLEME} get deploy prometheus -o jsonpath='{.status.readyReplicas}' 2>/dev/null)\" -ge 1 ]]"

  kontrol "uygulama pod'lari toplama isaretli" \
          "prometheus.io/scrape annotation'i yok - api.izleme.etkin=true" \
          -- bash -c "${KC} -n ${AD_ALANI} get pod -l app=api -o jsonpath='{.items[0].metadata.annotations}' 2>/dev/null | grep -q 'prometheus.io/scrape'"

  kontrol "metrik toplama icin ag yolu acilmis" \
          "izleme namespace'inden api'ye izin veren NetworkPolicy yok - hedefler DOWN kalir, Lab 3 adim 4" \
          -- bash -c "${KC} -n ${AD_ALANI} get netpol -o yaml 2>/dev/null | grep -q 'namespaceSelector'"

  kontrol "izleme namespace'i etiketlenmis" \
          "namespaceSelector label'a bakar; 'kubectl label namespace ${IZLEME} ad=${IZLEME}' gerekli" \
          -- bash -c "${KC} get namespace ${IZLEME} -o jsonpath='{.metadata.labels}' 2>/dev/null | grep -q '${IZLEME}'"

  # Asil kanit: hedefler gercekten UP mi
  TOPLAM=$((TOPLAM + 1))
  HEDEF="$(${KC} -n "${IZLEME}" run hedef-sorgu-$$ --rm -i --restart=Never --quiet \
      --image=curlimages/curl:8.11.1 -- \
      curl -s --max-time 20 'http://prometheus:9090/api/v1/targets?state=active' 2>/dev/null)"
  UP="$(printf '%s' "${HEDEF}" | python3 -c "
import sys, json
try: d = json.load(sys.stdin)['data']['activeTargets']
except Exception: print(0); raise SystemExit
print(sum(1 for t in d if t['labels'].get('job') == 'ctech-pods' and t['health'] == 'up'))" 2>/dev/null)"
  if [[ "${UP:-0}" -ge 1 ]]; then
    pass "uygulama hedefleri toplaniyor (${UP} pod UP)"
  else
    fail "hicbir ctech-pods hedefi UP degil - ag politikasi ya da annotation eksik"
  fi

  # RED metrikleri sorgulanabilir olmali.
  # Not: hata orani sorgusu, hic hata yoksa bos doner - bu DOGRU davranistir.
  # Bu yuzden "or vector(0)" ile sariyoruz: sorgunun calistigini test ediyoruz,
  # hata olustugunu degil.
  for ad in "Rate|sum(rate(ctech_http_requests_total[5m])) or vector(0)" \
            "Errors|sum(rate(ctech_http_request_errors_total[5m])) or vector(0)" \
            "Duration|histogram_quantile(0.95, sum(rate(ctech_http_request_duration_seconds_bucket[5m])) by (le)) or vector(0)"; do
    ETIKET="${ad%%|*}"; SORGU="${ad#*|}"
    TOPLAM=$((TOPLAM + 1))
    CEVAP="$(prom "/api/v1/query" "${SORGU}")"
    if printf '%s' "${CEVAP}" | grep -q '"status":"success"' && printf '%s' "${CEVAP}" | grep -q '"result":\[{'; then
      pass "RED - ${ETIKET} sorgusu calisiyor"
    else
      fail "RED - ${ETIKET} sorgusu basarisiz - metrik adi yanlis ya da Prometheus erisilemiyor"
    fi
  done

  # Uygulama hata sayacini gercekten yayiyor mu (deger sifir olabilir)
  TOPLAM=$((TOPLAM + 1))
  HAMMETRIK="$(${KC} -n "${AD_ALANI}" run metrik-$$ --rm -i --restart=Never --quiet \
      --image=curlimages/curl:8.11.1 --labels='app=web' -- \
      curl -s --max-time 20 "http://$(${KC} -n "${AD_ALANI}" get svc -o name 2>/dev/null | grep -E '/(.*-)?api$' | head -1 | cut -d/ -f2):3000/metrics" 2>/dev/null)"
  if printf '%s' "${HAMMETRIK}" | grep -q 'ctech_http_request_errors_total'; then
    pass "uygulama hata sayacini /metrics uzerinde yayiyor"
  else
    fail "/metrics ciktisinda ctech_http_request_errors_total yok"
  fi

  kontrol "metrik notu yazilmis" \
          "izleme/METRIK-NOTU.md yok - Lab 3 adim 6" \
          -- test -s "${REPO}/izleme/METRIK-NOTU.md"

  kontrol "RED ve USE ayrimi yazilmis" \
          "METRIK-NOTU.md icinde RED/USE ayrimi yok" \
          -- bash -c "grep -qi 'RED' '${REPO}/izleme/METRIK-NOTU.md' && grep -qi 'USE' '${REPO}/izleme/METRIK-NOTU.md'"

  kontrol "izleme manifestleri git'e eklenmis" \
          "izleme/ commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files izleme/ 2>/dev/null | grep -q yaml"
fi

# ---------------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: dashboard, alarm ve kapanis ---"

  kontrol "Grafana calisiyor" \
          "grafana deployment'i hazir degil - Lab 4 adim 1" \
          -- bash -c "[[ \"\$(${KC} -n ${IZLEME} get deploy grafana -o jsonpath='{.status.readyReplicas}' 2>/dev/null)\" -ge 1 ]]"

  kontrol "veri kaynaklari provisioning ile tanimli" \
          "grafana datasource ConfigMap'i yok - elle tiklanan yapilandirma pod silininde kaybolur" \
          -- bash -c "${KC} -n ${IZLEME} get configmap -o yaml 2>/dev/null | grep -q 'datasources'"

  kontrol "dashboard provisioning ile geliyor" \
          "grafana dashboard ConfigMap'i yok - Lab 4 adim 1" \
          -- bash -c "${KC} -n ${IZLEME} get configmap -o yaml 2>/dev/null | grep -qE 'dashboard|panel'"

  kontrol "Alertmanager calisiyor" \
          "alertmanager hazir degil - Lab 4 adim 5" \
          -- bash -c "[[ \"\$(${KC} -n ${IZLEME} get deploy alertmanager -o jsonpath='{.status.readyReplicas}' 2>/dev/null)\" -ge 1 ]]"

  # Alarm kurallari gercekten yuklenmis mi
  TOPLAM=$((TOPLAM + 1))
  KURAL="$(${KC} -n "${IZLEME}" run kural-sorgu-$$ --rm -i --restart=Never --quiet \
      --image=curlimages/curl:8.11.1 -- \
      curl -s --max-time 20 http://prometheus:9090/api/v1/rules 2>/dev/null)"
  SAYI="$(printf '%s' "${KURAL}" | python3 -c "
import sys, json
try: g = json.load(sys.stdin)['data']['groups']
except Exception: print(0); raise SystemExit
print(sum(len(x['rules']) for x in g))" 2>/dev/null)"
  if [[ "${SAYI:-0}" -ge 3 ]]; then
    pass "prometheus'a ${SAYI} alarm kurali yuklenmis"
  else
    fail "yuklenen alarm kurali sayisi ${SAYI:-0} - en az 3 bekleniyor"
  fi

  # Her kuralda 'for' suresi olmali (gurultu kesici)
  TOPLAM=$((TOPLAM + 1))
  FORSUZ="$(printf '%s' "${KURAL}" | python3 -c "
import sys, json
try: g = json.load(sys.stdin)['data']['groups']
except Exception: print(99); raise SystemExit
print(sum(1 for x in g for r in x['rules'] if not r.get('duration')))" 2>/dev/null)"
  if [[ "${FORSUZ:-99}" -eq 0 ]]; then
    pass "her alarm kuralinda 'for' suresi tanimli"
  else
    fail "${FORSUZ} kuralda 'for' yok - anlik sicramalar insan uyandirir (alert fatigue)"
  fi

  # Alarm mesajlari eyleme donuk olmali
  TOPLAM=$((TOPLAM + 1))
  BOSMESAJ="$(printf '%s' "${KURAL}" | python3 -c "
import sys, json
try: g = json.load(sys.stdin)['data']['groups']
except Exception: print(99); raise SystemExit
print(sum(1 for x in g for r in x['rules'] if not (r.get('annotations') or {})))" 2>/dev/null)"
  if [[ "${BOSMESAJ:-99}" -eq 0 ]]; then
    pass "her alarmin aciklama metni var"
  else
    fail "${BOSMESAJ} alarmda annotation yok - gece 03:00'te 'firing' mesaji ise yaramaz"
  fi

  kontrol "alarm alicisi tanimli" \
          "webhook alicisi yok - alarm cizgisi ucta kopuyor" \
          -- ${KC} -n "${IZLEME}" get deploy alarm-alici

  kontrol "SLO notu yazilmis" \
          "izleme/SLO-NOTU.md yok - Lab 4 adim 8" \
          -- test -s "${REPO}/izleme/SLO-NOTU.md"

  kontrol "SLO, SLI ve error budget tanimlanmis" \
          "SLO-NOTU.md icinde SLI/SLO/error budget ucu birden yok" \
          -- bash -c "grep -qi 'SLI' '${REPO}/izleme/SLO-NOTU.md' && grep -qi 'SLO' '${REPO}/izleme/SLO-NOTU.md' && grep -qiE 'error budget|hata b[uü]t[cç]e' '${REPO}/izleme/SLO-NOTU.md'"

  kontrol "alarmlar page/ticket/dashboard olarak siniflandirilmis" \
          "SLO-NOTU.md icinde alarm siniflandirmasi yok - Lab 4 adim 9" \
          -- bash -c "grep -qiE 'page|ticket' '${REPO}/izleme/SLO-NOTU.md'"

  kontrol "postmortem yazilmis" \
          "POSTMORTEM-CTECH-3391.md yok - Lab 4 adim 11" \
          -- test -s "${REPO}/POSTMORTEM-CTECH-3391.md"

  kontrol "postmortem aksiyon tablosu iceriyor" \
          "postmortem'de aksiyon/sahip/tarih yok - sahipsiz postmortem yazi alistirmasidir" \
          -- bash -c "grep -qiE 'aksiyon' '${REPO}/POSTMORTEM-CTECH-3391.md' && grep -qiE 'sahip' '${REPO}/POSTMORTEM-CTECH-3391.md'"

  kontrol "postmortem sansliydik bolumu var" \
          "postmortem'de 'sansliydik' basligi yok - daha kotusunun neden olmadigi sorulmali" \
          -- bash -c "grep -qiE '[SsŞş]ansl' '${REPO}/POSTMORTEM-CTECH-3391.md'"

  # Gun sonu: uygulama hala ayakta ve izleniyor
  kontrol "gun sonu: uygulama calisiyor" \
          "uygulamaya erisilemiyor" \
          -- bash -c "curl -sf --max-time 10 -o /dev/null http://localhost:30080/"
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] || exit 1
