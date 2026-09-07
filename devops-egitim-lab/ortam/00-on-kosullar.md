# On kosullar

Bu belge egitimden **once** tamamlanmasi gereken her seyi listeler. Egitim gunu sabahi
kurulum yapmayin; bir gun onceden bitirin ve `dogrula-ortam.sh` ile kaniti alin.

## 1. Makineler

| Rol | Adet | Isletim sistemi | vCPU | RAM | Disk | Not |
|---|---|---|---|---|---|---|
| Egitmen sunucusu (ortak servisler) | 1 | Ubuntu 24.04 LTS | 8 | 24 GB | 250 GB SSD | GitLab CE, Container Registry, SonarQube |
| Katilimci makinesi | 12 | Ubuntu 24.04 LTS | 4 | 8 GB | 80 GB SSD | Docker, GitLab Runner, k3s, Ansible |

Katilimci makinesi 2 vCPU ile de ayaga kalkar; ancak Gun 3 image build, Gun 7 cluster
kurulumu ve Gun 10 izleme yigini belirgin sekilde yavaslar. 4 vCPU onerilir.
Ayrintili kaynak hesabi icin `egitmen/zamanlama.md` icindeki tabloya bakin.

Katilimci makinelerine **root/sudo** erisimi zorunludur. k3s, Docker daemon
yapilandirmasi ve `/etc/hosts` duzenlemesi sudo ister.

## 2. Ag ve portlar

Katilimci makineleri egitmen sunucusuna ve birbirlerine ayni ag uzerinden erisebilmelidir.

### Egitmen sunucusunda acik olmasi gerekenler

| Port | Protokol | Servis | Kimden |
|---|---|---|---|
| 22 | TCP | SSH | Egitmen |
| 80 | TCP | GitLab web ve API | Tum katilimcilar |
| 5050 | TCP | GitLab Container Registry | Tum katilimcilar |
| 9000 | TCP | SonarQube | Tum katilimcilar |

### Katilimci makinesinde acik olmasi gerekenler

| Port | Protokol | Kullanan lab |
|---|---|---|
| 22 | TCP | Katilimci SSH erisimi |
| 3000 | TCP | Gun 2-3, `api` container |
| 8080 | TCP | Gun 2-3, `web` container |
| 6443 | TCP | Gun 7+, k3s API sunucusu (yerel) |
| 30080 | TCP | Gun 7+, k3s NodePort |
| 30090 | TCP | Gun 10, Prometheus NodePort |
| 30300 | TCP | Gun 10, Grafana NodePort |

Katilimci makineleri disariya (internete) cikamiyorsa `ortam/on-cekme-listesi.txt`
dosyasindaki imajlar egitmen sunucusuna cekilip registry'ye aynalanmalidir.
Kisitli ortam adimlari `ortam/kurulum-katilimci.sh` icinde `OFFLINE=1` ile calisir.

## 3. Isim cozumleme

DNS sunucusu kurmak yerine `/etc/hosts` kullanilir. Kurulum betigi bunu otomatik yazar,
ancak elle dogrulamak isterseniz her katilimci makinesinde su satir bulunmalidir:

```
<EGITMEN_IP>  gitlab.egitim.local registry.egitim.local sonar.egitim.local
```

`<EGITMEN_IP>` degerini egitmen sunucusunun katilimcilardan erisilebilen IP adresinden alin
(`ip -4 addr show scope global | awk '/inet/ {print $2}'`).

## 4. Registry TLS notu

Egitim ortaminda registry **TLS'siz** (HTTP) calisir. Bu yalnizca izole egitim agi icin
kabul edilebilir bir tercihtir. Docker ve k3s'e su ayar yapilir ve bu betiklerle otomatiktir:

- Docker: `/etc/docker/daemon.json` icinde `insecure-registries`
- k3s: `/etc/rancher/k3s/registries.yaml` icinde `configs` altinda `tls.insecure_skip_verify`

Kurumsal ortama tasirken bu adim yerine gercek sertifika kullanilir; Gun 9 sonunda bu fark
uzerine kisa bir tartisma yapmaniz onerilir.

## 5. Hesaplar

| Hesap | Nerede | Kim olusturur |
|---|---|---|
| `katilimci01` ... `katilimci12` | Egitmen sunucusu GitLab | `kurulum-ortak.sh` |
| `root` | GitLab yonetici | GitLab kurulumu |
| `admin` | SonarQube yonetici | `kurulum-ortak.sh` sifreyi degistirir |
| Linux kullanicisi | Katilimci makinesi | Altyapi ekibi, sudo yetkili |

Baslangic sifreleri `ortam/.olusan-sifreler.txt` dosyasina yazilir. Bu dosya kurulumdan sonra
egitmende kalir, katilimcilara tek tek dagitilir ve egitim sonunda silinir.

## 6. Kurulum sirasi

```bash
# 1) Egitmen sunucusunda
sudo ./ortam/kurulum-ortak.sh --katilimci-sayisi 12

# 2) Her katilimci makinesinde
sudo ./ortam/kurulum-katilimci.sh --egitmen-ip <EGITMEN_IP> --katilimci katilimci01

# 3) Her katilimci makinesinde (kanit)
./ortam/dogrula-ortam.sh --egitmen-ip <EGITMEN_IP>
```

`dogrula-ortam.sh` cikis kodu 0 vermeden egitime baslamayin.

## 7. Egitmenin elinde olmasi gerekenler

- Her katilimcinin makine IP'si ve SSH erisimi (yetismeyen katilimciya mudahale icin)
- GitLab root personal access token (`ortam/.olusan-sifreler.txt` icinde)
- Bu depo, egitmen sunucusunda `/opt/devops-egitim-lab` altinda
- Projeksiyon ve terminal yazi tipi en az 16 punto
