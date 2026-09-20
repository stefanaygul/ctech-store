#!/bin/sh
# Pipeline icin kubeconfig uretir: ci-deploy hesabinin token'i + kind API adresi.
# Runner job container'lari cluster'a host.docker.internal uzerinden ulasir;
# kind'in sertifikasi bu adi icermedigi icin TLS dogrulamasi kapali (lab ortami).
# Cikti: ci-kubeconfig.yaml (REPOYA KOYMAYIN; GitLab'da File tipi degisken olarak tanimlanir)
set -eu
PORT=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' | sed 's/.*://')
TOKEN=$(kubectl -n ci get secret ci-deploy-token -o jsonpath='{.data.token}' | base64 -d)
cat > ci-kubeconfig.yaml <<KC
apiVersion: v1
kind: Config
clusters:
  - name: kind-egitim
    cluster:
      server: https://host.docker.internal:$PORT
      insecure-skip-tls-verify: true
users:
  - name: ci-deploy
    user:
      token: $TOKEN
contexts:
  - name: ci
    context:
      cluster: kind-egitim
      user: ci-deploy
      namespace: test
current-context: ci
KC
echo "ci-kubeconfig.yaml yazildi (API port: $PORT)"
