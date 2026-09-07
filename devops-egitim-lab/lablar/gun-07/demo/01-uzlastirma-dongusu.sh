#!/usr/bin/env bash
# Gun 7 Modul 1 demosu: uzlastirma dongusu (reconciliation loop).
#
# Kubernetes'e ne yapmasini soylemezsiniz; ne olmasini istediginizi
# soylersiniz. Controller'lar surekli "istenen" ile "gerceklesen"i
# karsilastirir ve farki kapatir. Bu betik o dongunun calistigini gosterir.
set -euo pipefail

K="${KUBECTL:-kubectl}"
NS="${NS:-ctech-demo}"
baslik() { printf '\n\033[1m=== %s ===\033[0m\n' "$1"; }
bekle()  { until [[ "$($K -n "$NS" get pods -l app=demo --no-headers 2>/dev/null | grep -c Running)" -eq "$1" ]]; do sleep 1; done; }

trap '$K delete namespace "$NS" --ignore-not-found --wait=false >/dev/null 2>&1' EXIT

baslik "0. Hazirlik"
$K create namespace "$NS" --dry-run=client -o yaml | $K apply -f - >/dev/null
$K -n "$NS" create deployment demo --image=registry.k8s.io/pause:3.9 --replicas=3 >/dev/null 2>&1 || true
bekle 3
echo "  3 replicali bir Deployment olusturuldu."

baslik "1. Istenen durum nerede yaziyor"
echo "  spec.replicas  = $($K -n "$NS" get deploy demo -o jsonpath='{.spec.replicas}')   <- SIZIN istediginiz"
echo "  status.replicas= $($K -n "$NS" get deploy demo -o jsonpath='{.status.replicas}')   <- CLUSTER'in gerceklestirdigi"
echo
echo "  Her Kubernetes nesnesinde bu ikisi ayri durur. spec'i siz yazarsiniz,"
echo "  status'u controller yazar. Isin tamami bu ikisini esitlemektir."

baslik "2. Bir pod'u elle silin"
POD="$($K -n "$NS" get pods -l app=demo -o jsonpath='{.items[0].metadata.name}')"
echo "  Siliniyor: ${POD}"
$K -n "$NS" delete pod "$POD" --wait=false >/dev/null
echo "  Silindi. Simdi kimse bir sey yapmadan bekliyoruz..."
bekle 3
echo
$K -n "$NS" get pods -l app=demo --no-headers \
  | awk '$3 == "Running" {printf "  %-28s %-10s %s\n", $1, $3, $5}'
echo
echo "  Sayi yine 3. Yeni bir pod'un yasi digerlerinden kucuk."
echo "  Kimse 'pod yarat' demedi; ReplicaSet controller farki gordu ve kapatti."

baslik "3. Controller'i yaniltmayi deneyin: ReplicaSet'i elle degistirin"
RS="$($K -n "$NS" get rs -l app=demo -o jsonpath='{.items[0].metadata.name}')"
echo "  ReplicaSet ${RS} -> replicas=1 yapiliyor (Deployment hala 3 istiyor)"
$K -n "$NS" scale rs "$RS" --replicas=1 >/dev/null
sleep 2
echo "  Birkac saniye sonra:"
echo "    ReplicaSet spec.replicas = $($K -n "$NS" get rs "$RS" -o jsonpath='{.spec.replicas}')"
echo "    Calisan pod sayisi       = $($K -n "$NS" get pods -l app=demo --no-headers | grep -c Running)"
echo
echo "  Deployment controller, ReplicaSet'i istedigi degere geri cekti."
echo "  Zincir soyle isliyor:"
echo "    Deployment controller -> ReplicaSet'i duzeltir"
echo "    ReplicaSet controller -> Pod'lari duzeltir"
echo "    Scheduler             -> Pod'a dugum secer"
echo "    kubelet               -> Dugumde container'i calistirir"

baslik "4. Peki bu bilgi nerede duruyor"
echo "  etcd'de. API sunucusu tek yazma noktasidir; controller'lar da,"
echo "  kubectl de, kubelet de yalnizca API sunucusuyla konusur."
echo
$K get pods -n kube-system --no-headers 2>/dev/null \
  | awk '/etcd|apiserver|controller-manager|scheduler|kube-proxy|coredns/ {printf "  %s\n", $1}' | head -8 \
  || echo "  (yonetilen cluster'da control plane pod'lari gorunmez)"

baslik "5. Olay kaydini okuyun"
$K -n "$NS" get events --sort-by=.lastTimestamp 2>/dev/null \
  | tail -6 | awk '{printf "  %s\n", substr($0, 1, 110)}'

baslik "6. Cikarim"
cat <<'EOF'
  Imperative:  "su pod'u yarat"       -> siz sorumlusunuz, dustugunde biter
  Declarative: "3 tane calissin"      -> controller sorumlu, surekli duzeltir

  Bu yuzden uretimde ciplak Pod calistirilmaz. Pod'u bir Deployment,
  StatefulSet, DaemonSet ya da Job yonetmelidir; yoksa dugum yeniden
  baslatildiginda pod geri gelmez.

  Ayni mantik Gun 9'da Argo CD ile git deposuna kadar uzanacak:
  istenen durum git'te, uzlastirmayi Argo CD yapacak.
EOF
