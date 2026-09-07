# Gün 2 — Container Teknolojisi ve Docker

**Müfredat amacı:** Container'ın ne olduğunu kavramsal düzeyde gerçekten
anlamak ve uygulamayı containerize etmek.

**Gün sonu çıktısı:** Uygulama container olarak çalışıyor ve dışarıdan
istek alabiliyor.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Container nedir | [Çekirdek araçlarıyla elle mini container](LAB-1-mini-container.md) | 35 dk |
| 2 · Docker CLI ile çalışma | [Veritabanı, volume, ağ ve DNS](LAB-2-docker-cli.md) | 40 dk |
| 3 · Dockerfile yazımı | [Örnek uygulama için Dockerfile](LAB-3-dockerfile.md) | 40 dk |
| 4 · Dockerfile best practice | [Refactor ve öncesi/sonrası ölçüm](LAB-4-best-practice.md) | 35 dk |

Toplam lab süresi: 150 dk.

## Eğitmen demoları

Müfredatın Modül 1'inde "Demo: Çekirdek araçlarıyla elle mini container
oluşturma" satırı var. Bu demo dört çalıştırılabilir betik halinde hazır.
Projeksiyondan gösterin; katılımcılar sonra kendileri tekrarlar.

```bash
cd ~/lab/lablar/gun-02/demo
sudo ./01-mini-container.sh            # namespace + chroot ile elle container
sudo ./02-katmanli-dosya-sistemi.sh    # overlayfs, silinen sırrın katmanda kalması
sudo ./03-cgroup-kaynak-siniri.sh      # bellek limiti ve 137 çıkış kodu
./04-pid1-sinyal.sh                    # exec form ile shell form farkı
```

`--hizli` bayrağıyla beklemeden çalışırlar; hazırlık yaparken kullanın.

| Demo | Hangi modülde | Ne gösterir |
|---|---|---|
| 01 | Modül 1 | Host Ubuntu, container Alpine, 0 süreç, 0 IP. Docker kullanılmadan. |
| 02 | Modül 1 | `rm` sonrası parola alt katmanda hâlâ okunabiliyor |
| 03 | Modül 1 | Bellek limiti aşılınca çıkış kodu 137, `docker run -m` ile aynı |
| 04 | Modül 3 | Shell form 10 sn ve 137, exec form 1 sn ve 0 |

**Ön koşul:** Demolar Linux gerektirir. 01, 02 ve 03 root ister.
01 ve 02 kök dosya sistemi çıkarmak için docker ister.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 10:05 | Modül 1 anlatım + demo 01, 02, 03 |
| 10:05 - 10:40 | Lab 1 |
| 10:40 - 10:55 | Ara |
| 10:55 - 11:40 | Modül 2 anlatım |
| 11:40 - 12:20 | Lab 2 |
| 12:20 - 13:15 | Öğle |
| 13:15 - 14:00 | Modül 3 anlatım + demo 04 |
| 14:00 - 14:40 | Lab 3 |
| 14:40 - 14:55 | Ara |
| 14:55 - 15:35 | Modül 4 anlatım |
| 15:35 - 16:10 | Lab 4 |
| 16:10 - 16:20 | Kapanış, `dogrula.sh` |

## Başlamadan önce

```bash
cp ~/lab/lablar/gun-02/calisma-kagidi.md ~/gun-02-calisma-kagidi.md
docker info --format 'Docker: {{.ServerVersion}}'
stat -fc %T /sys/fs/cgroup      # cgroup2fs olmalı
```

Gün 1'i tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-02/gun-02-baslangic.sh
```

## Gün sonunda

```bash
~/lab/lablar/gun-02/dogrula.sh
```

## Bu klasördeki dosyalar

| Dosya | Kim için |
|---|---|
| `LAB-*.md` | Katılımcı |
| `demo/*.sh` | Eğitmen çalıştırır |
| `calisma-kagidi.md` | Katılımcı doldurur |
| `ipuclari.md` | Lab 3'te takılınca sırayla okunur |
| `olcum-tablosu.md` | Lab 4'te doldurulur |
| `dogrula.sh` | Gün sonu kontrol |
| `cozum/` | Yalnızca ertesi gün yakalama için |
