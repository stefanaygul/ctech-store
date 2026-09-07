# Ansible hedef sunucusu imaji

Gun 6 lablarinda kullanilan hedef sunuculari (`app1`, `app2`) uretir.
Bunlar icinde systemd calisan Ubuntu 24.04 container'laridir; Ansible
acisindan normal Linux sunuculardan farksizdirlar.

Icerik:

- systemd (PID 1 olarak `/sbin/init`)
- OpenSSH sunucusu
- Node.js 20 (resmi ikili paket)
- NOPASSWD sudo yetkili `deploy` kullanicisi
- Python 3 (Ansible icin)

`authorized_keys` dosyasi `kurulum-katilimci.sh` tarafindan katilimcinin
`~/.ssh/ctech_lab.pub` anahtariyla degistirilir. Depoda duran hali yalnizca
yer tutucudur.

Elle build ve calistirma:

```bash
cp ~/.ssh/ctech_lab.pub ortam/ansible-hedef/authorized_keys
docker build -t ctech-hedef:1.0 ortam/ansible-hedef

docker network create ctech-lab
docker run -d --name ctech-app1 --hostname app1 --network ctech-lab \
  --privileged --cgroupns=host \
  -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run --tmpfs /run/lock \
  -p 2201:22 ctech-hedef:1.0
```

`--privileged` ve cgroup baglamasi systemd'nin container icinde calismasi
icin gereklidir. Bu yalnizca egitim ortami icin kabul edilebilir bir tercihtir.
