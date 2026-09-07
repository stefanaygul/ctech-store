#!/usr/bin/env bash
#
# Gun 7 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum modulleri
#   ./dogrula.sh 3      # sadece Modul 3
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

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}
# KUBECTL cok kelimeli olabilir; kasitli olarak tirnaksiz genisletiyoruz.
# shellcheck disable=SC2086
kc() { ${KUBECTL:-kubectl} "$@"; }
kn() { kc -n "${AD_ALANI}" "$@"; }
# bash -c ile calisan kontroller fonksiyon goremez; onlar icin disa aktar.
export KUBECTL AD_ALANI
export -f kc kn 2>/dev/null || true

kc version --client >/dev/null 2>&1 || { echo "[FAIL] kubectl yok"; echo "0/1 kontrol gecti"; exit 1; }

# ---------------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: cluster ve uzlastirma dongusu ---"

  kontrol "cluster'a erisilebiliyor" \
          "API sunucusuna baglanilamiyor - 'sudo systemctl status k3s'" \
          -- kc get nodes

  TOPLAM=$((TOPLAM + 1))
  HAZIR="$(kc get nodes --no-headers 2>/dev/null | awk '$2 == "Ready"' | wc -l | tr -d ' ')"
  if [[ "${HAZIR}" -ge 1 ]]; then
    pass "en az bir dugum Ready (${HAZIR} adet)"
  else
    fail "hicbir dugum Ready degil - CNI ayaga kalkmamis olabilir"
  fi

  kontrol "kubeconfig kendi kullanicinizda" \
          "~/.kube/config yok - kurulum betigi --kullanici ile calistirilmali" \
          -- test -r "${HOME}/.kube/config"

  kontrol "cluster DNS'i calisiyor" \
          "CoreDNS pod'u ayakta degil - servis adlari cozulmez" \
          -- bash -c "${KUBECTL:-kubectl} get pods -n kube-system 2>/dev/null | grep -qE 'coredns.*Running'"

  # Uzlastirma dongusu gercekten calisiyor mu: pod sil, geri gelsin
  TOPLAM=$((TOPLAM + 1))
  TESTNS="dogrulama-$$"
  if kc create namespace "${TESTNS}" >/dev/null 2>&1 \
     && kc -n "${TESTNS}" create deployment uzlas --image=registry.k8s.io/pause:3.9 --replicas=2 >/dev/null 2>&1; then
    BEKLE=0
    until [[ "$(kc -n "${TESTNS}" get pods --no-headers 2>/dev/null | grep -c Running)" -eq 2 || "${BEKLE}" -ge 60 ]]; do
      sleep 2; BEKLE=$((BEKLE + 2))
    done
    ILK="$(kc -n "${TESTNS}" get pods -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
    kc -n "${TESTNS}" delete pod "${ILK}" --wait=false >/dev/null 2>&1
    BEKLE=0
    until [[ "$(kc -n "${TESTNS}" get pods --no-headers 2>/dev/null | grep -c Running)" -eq 2 || "${BEKLE}" -ge 60 ]]; do
      sleep 2; BEKLE=$((BEKLE + 2))
    done
    if [[ "$(kc -n "${TESTNS}" get pods --no-headers 2>/dev/null | grep -c Running)" -eq 2 ]]; then
      pass "uzlastirma dongusu calisiyor (silinen pod geri geldi)"
    else
      fail "silinen pod geri gelmedi - controller-manager calismiyor olabilir"
    fi
    kc delete namespace "${TESTNS}" --wait=false >/dev/null 2>&1
  else
    fail "test namespace'i olusturulamadi - yetki sorunu olabilir"
  fi

  kontrol "registry'den imaj cekilebiliyor" \
          "ctech namespace'inde calisan pod yok - registry erisimi dogrulanmamis" \
          -- bash -c "${KUBECTL:-kubectl} -n ${AD_ALANI} get pods --no-headers 2>/dev/null | grep -q Running"
fi

# ---------------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: workload nesneleri ---"

  kontrol "manifest dizini var" \
          "${K8S} yok - Lab 2 adim 1" \
          -- test -d "${K8S}"

  kontrol "namespace manifesti yazilmis" \
          "00-namespace.yaml yok" \
          -- bash -c "ls '${K8S}'/*namespace*.yaml >/dev/null 2>&1"

  kontrol "ctech namespace'i olusturulmus" \
          "namespace yok - kubectl apply -f k8s/ calistirildi mi" \
          -- kc get namespace "${AD_ALANI}"

  for d in postgres redis api web; do
    kontrol "${d} deployment'i calisiyor" \
            "${d} deployment'i yok ya da hazir degil" \
            -- bash -c "[[ \"\$(${KUBECTL:-kubectl} -n ${AD_ALANI} get deploy ${d} -o jsonpath='{.status.readyReplicas}' 2>/dev/null)\" -ge 1 ]]"
  done

  kontrol "api iki replica ile calisiyor" \
          "api replica sayisi 2 degil - Lab 2 adim 4" \
          -- bash -c "[[ \"\$(${KUBECTL:-kubectl} -n ${AD_ALANI} get deploy api -o jsonpath='{.spec.replicas}' 2>/dev/null)\" -eq 2 ]]"

  # Selector ile template label'lari tutuyor mu (en sik hata)
  TOPLAM=$((TOPLAM + 1))
  SEL="$(kn get deploy api -o jsonpath='{.spec.selector.matchLabels.app}' 2>/dev/null)"
  TPL="$(kn get deploy api -o jsonpath='{.spec.template.metadata.labels.app}' 2>/dev/null)"
  if [[ -n "${SEL}" && "${SEL}" == "${TPL}" ]]; then
    pass "selector ile pod label'lari uyusuyor (${SEL})"
  else
    fail "selector '${SEL}' ile template label '${TPL}' farkli - Deployment kendi pod'larini tanimaz"
  fi

  # Init container gercekten tanimli mi
  kontrol "api'de init container tanimli" \
          "initContainers yok - Lab 2 adim 8" \
          -- bash -c "[[ -n \"\$(${KUBECTL:-kubectl} -n ${AD_ALANI} get deploy api -o jsonpath='{.spec.template.spec.initContainers[0].name}' 2>/dev/null)\" ]]"

  # Asil kanit: uygulama gercekten cevap veriyor mu
  TOPLAM=$((TOPLAM + 1))
  CEVAP="$(kn run dogrulama-$$ --rm -i --restart=Never --image=curlimages/curl:8.11.1 --quiet -- \
            curl -s --max-time 10 http://api:3000/health 2>/dev/null)"
  if printf '%s' "${CEVAP}" | grep -q '"status":"UP"'; then
    pass "api kume icinden saglik kontrolune cevap veriyor"
  else
    fail "api /health cevabi alinamadi - 'kubectl -n ${AD_ALANI} logs -l app=api'"
  fi

  kontrol "workload turleri notu yazilmis" \
          "k8s/WORKLOAD-NOTU.md yok - Lab 2 adim 10" \
          -- test -s "${K8S}/WORKLOAD-NOTU.md"

  kontrol "manifestler git'e eklenmis" \
          "k8s/ commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files k8s/ | grep -q yaml"
fi

# ---------------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: service discovery ve networking ---"

  kontrol "api servisi tanimli" \
          "api Service'i yok" \
          -- kn get svc api

  # En onemli kontrol: endpoint gercekten dolu mu
  TOPLAM=$((TOPLAM + 1))
  EP="$(kn get endpoints api -o jsonpath='{.subsets[0].addresses[*].ip}' 2>/dev/null)"
  SAYI="$(printf '%s' "${EP}" | wc -w | tr -d ' ')"
  if [[ "${SAYI}" -ge 2 ]]; then
    pass "api servisi ${SAYI} pod'a yonlendiriyor"
  else
    fail "api endpoint sayisi ${SAYI} - selector pod label'lariyla eslesmiyor olabilir"
  fi

  kontrol "NodePort servisi tanimli" \
          "web-nodeport yok - Lab 3 adim 2" \
          -- kn get svc web-nodeport

  kontrol "NodePort 30080 uzerinden cevap veriyor" \
          "http://localhost:30080 cevap vermiyor - guvenlik duvari ya da servis yanlis" \
          -- bash -c "curl -sf --max-time 10 -o /dev/null http://localhost:30080/"

  kontrol "Ingress tanimli" \
          "Ingress nesnesi yok - Lab 3 adim 3" \
          -- kn get ingress

  TOPLAM=$((TOPLAM + 1))
  IHOST="$(kn get ingress -o jsonpath='{.items[0].spec.rules[0].host}' 2>/dev/null)"
  if [[ -n "${IHOST}" ]]; then
    pass "Ingress kurali bir host adina bagli (${IHOST})"
  else
    fail "Ingress'te host tanimi yok - L7 yonlendirmenin anlami kalmaz"
  fi

  kontrol "headless service tanimli" \
          "clusterIP: None olan bir Service yok - Lab 3 adim 7" \
          -- bash -c "${KUBECTL:-kubectl} -n ${AD_ALANI} get svc -o jsonpath='{.items[*].spec.clusterIP}' 2>/dev/null | grep -q None"

  kontrol "servis adi kume icinden cozuluyor" \
          "api adi DNS'te cozulmuyor - CoreDNS kontrol edin" \
          -- bash -c "${KUBECTL:-kubectl} -n ${AD_ALANI} run dns-$$ --rm -i --restart=Never --image=busybox:1.36 --quiet -- nslookup api 2>/dev/null | grep -q 'Address'"
fi

# ---------------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: sorun giderme pratigi ---"

  kontrol "teshis notu yazilmis" \
          "k8s/TESHIS-NOTU.md yok - Lab 4 adim 0" \
          -- test -s "${K8S}/TESHIS-NOTU.md"

  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${K8S}/TESHIS-NOTU.md" ]]; then
    VAKA="$(grep -cE '^## Vaka' "${K8S}/TESHIS-NOTU.md" 2>/dev/null)"
    if [[ "${VAKA}" -ge 5 ]]; then
      pass "bes vakanin tamami not edilmis"
    else
      fail "teshis notunda ${VAKA} vaka var, 5 bekleniyor"
    fi
  else
    fail "teshis notu olmadan vaka sayisi kontrol edilemez"
  fi

  # 'Kök neden' satiri her vakada dolu mu. Turkce karakterden bagimsiz
  # olmasi icin satir sonundaki iki nokta ve sonrasindaki metni ariyoruz.
  TOPLAM=$((TOPLAM + 1))
  NEDEN="$(grep -cE '^- K.k neden: +.' "${K8S}/TESHIS-NOTU.md" 2>/dev/null)"
  if [[ "${NEDEN:-0}" -ge 5 ]]; then
    pass "bes vakanin da kok neden alani doldurulmus"
  else
    fail "${NEDEN:-0} vakada kok neden yazili, 5 bekleniyor - duzeltmeden once teshis yazilmali"
  fi

  kontrol "belirti-komut tablosu doldurulmus" \
          "TESHIS-NOTU.md icinde belirti tablosu yok - Lab 4 adim 5" \
          -- bash -c "grep -qi 'ImagePullBackOff' '${K8S}/TESHIS-NOTU.md' && grep -qi 'OOMKilled' '${K8S}/TESHIS-NOTU.md'"

  kontrol "bozuk namespace temizlenmis" \
          "ctech-bozuk namespace'i duruyor - 'kubectl delete namespace ctech-bozuk'" \
          -- bash -c "! ${KUBECTL:-kubectl} get namespace ctech-bozuk >/dev/null 2>&1"

  kontrol "teshis notu git'e eklenmis" \
          "TESHIS-NOTU.md commit edilmemis" \
          -- git -C "${REPO}" ls-files --error-unmatch k8s/TESHIS-NOTU.md

  # Gun sonu cikti: uygulama hala ayakta ve disaridan erisilebilir
  kontrol "gun sonu: uygulama disaridan erisilebilir" \
          "NodePort ya da Ingress uzerinden erisim yok - gun sonu ciktisi saglanmamis" \
          -- bash -c "curl -sf --max-time 10 -o /dev/null http://localhost:30080/"
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] || exit 1
