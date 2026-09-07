# Gün 2 · Modül 1 — Container nedir
## Lab: Çekirdek araçlarıyla elle mini container

**Süre:** 35 dk · **Ön koşul:** root yetkisi, Docker

### Modülden hatırlayın

- Linux çekirdeğinde "container" diye bir nesne yoktur. Container üç
  mekanizmanın birleşimidir.
- **namespace** sürecin neyi *gördüğünü* kısıtlar: pid, mnt, net, uts, ipc, user, cgroup.
- **cgroup** sürecin ne kadar *kullandığını* kısıtlar: bellek, CPU, süreç sayısı.
- **Kök dosya sistemi** sürecin hangi *dosyaları* gördüğünü belirler. İmaj,
  bu ağacın tar arşividir.
- Bellek limiti aşılınca süreç **öldürülür**, CPU limiti aşılınca **yavaşlatılır**.

### Ne yapacaksınız

Eğitmenin demoda gösterdiğini kendiniz tekrarlayacaksınız. Docker
kullanmadan, `unshare` ve `chroot` ile kendi container'ınızı kuracak,
sonra ona bir bellek sınırı koyup çekirdeğe öldürteceksiniz.

Gözlemlerinizi çalışma kâğıdına yazacaksınız.

### Başlamadan önce

```bash
sudo -v
command -v unshare docker
stat -fc %T /sys/fs/cgroup
```

Son komutun çıktısı `cgroup2fs` olmalı. Değilse eğitmene haber verin.

Çalışma kâğıdını hazırlayın:

```bash
cp ~/lab/lablar/gun-02/calisma-kagidi.md ~/gun-02-calisma-kagidi.md
```

### Adımlar

#### 1. Kendi kök dosya sisteminizi çıkarın (5 dk)

Demoda Alpine kullanıldı. Siz **Debian** kullanın; host'unuz Ubuntu olduğu
için farkı daha net göreceksiniz.

```bash
mkdir -p ~/mini/rootfs
KAP=$(docker create debian:12-slim)
docker export "$KAP" | tar -x -C ~/mini/rootfs
docker rm "$KAP"
ls ~/mini/rootfs
du -sh ~/mini/rootfs
```

Çalışma kâğıdına yazın: kaç üst düzey dizin çıktı, toplam boyut ne?

#### 2. En küçük izolasyonla başlayın (5 dk)

Yalnızca hostname'i ayırın. Tek namespace.

```bash
sudo unshare --uts bash
```

İçeride:

```bash
hostname deneme-1
hostname
ps aux | head -3
exit
```

Çalışma kâğıdına yazın: `ps aux` içeride ne gösterdi? Neden?

#### 3. Süreçleri gizleyin (5 dk)

```bash
sudo unshare --pid --fork --mount-proc bash
```

İçeride:

```bash
ps aux
echo $$
exit
```

`echo $$` ne yazdı? Bu sayı neden anlamlı?

Şimdi `--mount-proc` parametresini **kaldırıp** tekrar deneyin:

```bash
sudo unshare --pid --fork bash
ps aux | wc -l
exit
```

`ps aux` yine host'un süreçlerini gösteriyor. Neden? Çalışma kâğıdına yazın.

İpucu: `ps` bilgisini `/proc` dizininden okur. Yeni PID namespace açıldı ama
`/proc` hâlâ host'un `/proc`'u.

#### 4. Kendi container'ınızı birleştirin (10 dk)

Şimdi hepsini birleştirin. Komutu **kendiniz kurun**, aşağıdan kopyalamayın.

Gereken parçalar:

| Parça | Ne için |
|---|---|
| `unshare` | namespace açar |
| `--pid --fork --mount-proc` | süreçleri gizler |
| `--mount --uts --ipc --net` | dosya sistemi, hostname, IPC ve ağı ayırır |
| `chroot ~/mini/rootfs` | 1. adımda çıkardığınız kök dizini kullanır |
| `/bin/bash` | içeride çalışacak komut |

İçeride şunları doğrulayın ve çalışma kâğıdına yazın:

| Kontrol | Komut | Beklenen |
|---|---|---|
| Hangi dağıtım | `cat /etc/os-release \| head -1` | Debian |
| Host hangi dağıtım | (çıkıp) `cat /etc/os-release \| head -1` | Ubuntu |
| Görünen süreç | `ps aux \| wc -l` | çok az |
| IP adresi | `ip -o addr show \| wc -l` | 0 |

Referans sonuç (demoda ölçülen):

```
HOST tarafı:
  hangi dağıtım : Ubuntu 24.04.4 LTS
  görünen süreç : 5 adet
  IP adresi     : 3 adet

CONTAINER tarafı:
  hangi dağıtım : Alpine Linux v3.20
  hostname      : mini-container
  görünen süreç : 0 adet
  IP adresi     : 0 adet
```

#### 5. Kaynak sınırı koyun ve çarpın (10 dk)

Kendi cgroup'unuzu kurun.

```bash
sudo mkdir -p /sys/fs/cgroup/benim-cgroup
echo 32M | sudo tee /sys/fs/cgroup/benim-cgroup/memory.max
echo 0   | sudo tee /sys/fs/cgroup/benim-cgroup/memory.swap.max
```

İkinci satır önemlidir. Takas açıksa süreç öldürülmez, yavaşlar.

Önce limitsiz deneyin:

```bash
python3 -c "a = bytearray(200*1024*1024); print('ayrildi')"
```

Şimdi cgroup içinde aynı işi yapın:

```bash
sudo bash -c '
  echo $BASHPID > /sys/fs/cgroup/benim-cgroup/cgroup.procs
  python3 -c "a = bytearray(200*1024*1024); print(\"ayrildi\")"
'
echo "cikis kodu: $?"
cat /sys/fs/cgroup/benim-cgroup/memory.events | head -4
```

Gerçek çıktı:

```
Killed
cikis kodu: 137
low 0
high 0
max 35
oom 1
```

Çalışma kâğıdına yazın: limit, denenen miktar, çıkış kodu, `oom_kill` sayacı.

Son soru: **Bu çıkış kodunu bu eğitimde başka nerede göreceksiniz?**

Temizlik:

```bash
sudo rmdir /sys/fs/cgroup/benim-cgroup
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-02/dogrula.sh 1
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `unshare: operation not permitted` | root değilsiniz | `sudo` ile çalıştırın |
| `chroot: failed to run command '/bin/bash'` | Kök dizinde bash yok | `debian:12-slim` içinde vardır; alpine kullandıysanız `/bin/sh` |
| İçeride `ps aux` host süreçlerini gösteriyor | `--mount-proc` verilmedi | Parametreyi ekleyin |
| İçeride `ip` komutu yok | Minimal imajda araç yok | `cat /proc/net/dev` deneyin |
| `mkdir /sys/fs/cgroup/...` "read-only file system" | cgroup v1 ya da kısıtlı ortam | `stat -fc %T /sys/fs/cgroup` çıktısı `cgroup2fs` olmalı |
| `memory.max` yazıldı ama süreç ölmüyor | Takas açık | `memory.swap.max` değerini de 0 yapın |
| `docker export` boş çıktı | Container oluşturulamadı | `docker create` çıktısındaki kimliği kullandığınızdan emin olun |

### Bitirdiyseniz

- `unshare --user --map-root-user bash` çalıştırın. İçeride `id` ne diyor,
  dışarıda o süreç hangi kullanıcı? **Rootless container** kavramının temeli budur.
- Çalışan bir Docker container'ının ağ namespace'ine girin:
  ```bash
  docker run -d --name x nginx
  sudo nsenter --target $(docker inspect -f '{{.State.Pid}}' x) --net ip addr
  docker rm -f x
  ```
  Docker'ın oluşturduğu `eth0` arayüzünü görün.
- `sudo ls -l /proc/$(docker inspect -f '{{.State.Pid}}' <container>)/ns/` ile
  bir container'ın namespace kimliklerini okuyup host'unkilerle karşılaştırın.
  Hangileri farklı, hangileri aynı?
- `cpu.max` ile CPU sınırı koyup bir döngü çalıştırın. Süreç ölüyor mu,
  yavaşlıyor mu? Bellek limitiyle farkı nedir?
