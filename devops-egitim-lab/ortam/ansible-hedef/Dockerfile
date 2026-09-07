# Gun 6 Ansible hedef sunucusu simulasyonu.
# Gercek bir sunucu gibi davranir: systemd calisir, SSH ile baglanilir, servis yonetilir.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV container=docker

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      systemd systemd-sysv dbus dbus-user-session \
      openssh-server sudo python3 python3-apt \
      iproute2 iputils-ping curl ca-certificates xz-utils less vim-tiny procps \
 && rm -rf /var/lib/apt/lists/*

# Container icinde anlamsiz olan unit'leri devre disi birak
RUN rm -f /lib/systemd/system/multi-user.target.wants/* \
          /etc/systemd/system/*.wants/* \
          /lib/systemd/system/local-fs.target.wants/* \
          /lib/systemd/system/sockets.target.wants/*udev* \
          /lib/systemd/system/sockets.target.wants/*initctl* \
          /lib/systemd/system/sysinit.target.wants/systemd-tmpfiles-setup.service \
 && systemctl set-default multi-user.target \
 && systemctl enable ssh

# Node.js 20 calisma zamani (resmi ikili paket, mimariye gore)
ARG NODE_VERSION=20.20.2
RUN set -eux; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in \
      amd64) node_arch=x64 ;; \
      arm64) node_arch=arm64 ;; \
      *) echo "desteklenmeyen mimari: $arch" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${node_arch}.tar.xz" -o /tmp/node.tar.xz; \
    tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 \
        --exclude CHANGELOG.md --exclude LICENSE --exclude README.md; \
    rm /tmp/node.tar.xz; \
    node --version

RUN mkdir -p /run/sshd \
 && useradd -m -s /bin/bash deploy \
 && echo 'deploy ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/deploy \
 && chmod 440 /etc/sudoers.d/deploy \
 && mkdir -p /home/deploy/.ssh \
 && chmod 700 /home/deploy/.ssh

COPY authorized_keys /home/deploy/.ssh/authorized_keys
RUN chown -R deploy:deploy /home/deploy/.ssh && chmod 600 /home/deploy/.ssh/authorized_keys

STOPSIGNAL SIGRTMIN+3
EXPOSE 22
CMD ["/sbin/init"]
