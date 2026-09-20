#!/bin/sh
# kind node'larinin GitLab registry'sinden (HTTP, sertifikasiz) image cekebilmesi icin:
#  1) containerd'ye registry yapilandirma dizinini (certs.d) tanitir  (kind varsayilan: bos)
#  2) gitlab.local:5050 icin "HTTP kullan" der
# Dosyalar node container'inin diskinde kalir; Docker Desktop yeniden baslasa da bozulmaz.
# Cluster SIFIRDAN yaratilirsa tekrar calistirin. Idempotent: iki kez calistirmak zarar vermez.
set -eu
REG="gitlab.local:5050"
for node in $(kind get nodes --name egitim); do
  docker exec "$node" sh -c "
    grep -q 'config_path = \"/etc/containerd/certs.d\"' /etc/containerd/config.toml || cat >> /etc/containerd/config.toml <<'TOML'

# Gun 9: registry ayarlari /etc/containerd/certs.d altindan okunsun (kind-registry-ayarla.sh)
[plugins.\"io.containerd.grpc.v1.cri\".registry]
  config_path = \"/etc/containerd/certs.d\"
TOML
    mkdir -p /etc/containerd/certs.d/$REG
    cat > /etc/containerd/certs.d/$REG/hosts.toml <<TOML
server = \"http://$REG\"

[host.\"http://$REG\"]
  capabilities = [\"pull\", \"resolve\"]
TOML
    systemctl restart containerd
  "
  echo "$node: tamam"
done
