# Yetismeyen katilimci

Bu egitimde her gunun ciktisi ertesi gunun girdisidir. Gun 4'u bitiremeyen
katilimci Gun 5'e baslayamaz. Bu belge o durumu **sinifi bekletmeden**
cozer.

## Temel arac: gun basi baslangic betigi

```bash
KATILIMCI=<kullanici-adi> ~/lab/lablar/gun-0N/gun-0N-baslangic.sh
```

Betik su uc isi yapar:

1. Depo yoksa `uygulama/` dizininden olusturur
2. 1'den N-1'e kadar tum gunlerin cozum dosyalarini sirayla uygular
3. `cozum/gun-(N-1)` adinda bir dal olusturup commit atar

Sonuc: katilimci onceki gunlerin ciktisina sahip olur ve o gunun labina
baslayabilir.

```bash
# Ornek: Gun 5'e yetisemeyen katilimci
KATILIMCI=katilimci07 ~/lab/lablar/gun-05/gun-05-baslangic.sh
```

Kendi calismasini kaybetmek istemiyorsa once commit ettirin.
Calisma agaci kirliyse betik durur ve uyarir. Gozden cikarilabilirse:

```bash
KATILIMCI=katilimci07 ~/lab/lablar/gun-05/gun-05-baslangic.sh --zorla
```

## Betigin yapmadiklari

Baslangic betigi **yalnizca depo icerigini** kurar. Su isler katilimcinin
kendi makinesinde yapilmis olmali:

| Is | Hangi lab | Betik yapar mi |
|---|---|---|
| GitLab deposuna push | Gun 1 Modul 2 | Hayir |
| Registry'ye docker login | Gun 1 Modul 4 | Hayir |
| Ansible hedef container'lari | Gun 6 Modul 1 | Hayir |
| GitLab Runner kaydi | Gun 4 Modul 2 | Hayir |
| GitLab token dosyasi | Gun 4 Modul 2 | Hayir |
| SonarQube projesi ve token | Gun 5 Modul 2 | Hayir |
| k3s cluster kurulumu | Gun 7 Modul 1 | Hayir |
| Argo CD kurulumu | Gun 9 Modul 2 | Hayir |
| Konfigurasyon deposu (ikinci depo) | Gun 9 Modul 2 | Hayir |
| Izleme yigini (Loki, Prometheus, Grafana) | Gun 10 Modul 1 ve 3 | Hayir |

**Tek istisna:** Gun 7 ve sonrasinda betik `ansible/.vault-pass` dosyasini
geri koyar. Bu dosya bilerek `.gitignore` icindedir, yani cozum dallarinda
tasinmaz; olmadan katilimci Gun 6'da yazdigi playbook'u calistiramaz.

Bunlar makine durumudur, depo icerigi degildir. Asagidaki tabloda
her gun icin ne gerektigi var.

## Gun bazinda yakalama listesi

| Gune baslamak icin | Depo (betik halleder) | Makine durumu (elle) |
|---|---|---|
| Gun 2 | Gun 1 sonu | GitLab deposu, docker login |
| Gun 3 | Gun 2 sonu (Dockerfile) | - |
| Gun 4 | Gun 3 sonu (multi-stage, compose) | - |
| Gun 5 | Gun 4 sonu (pipeline) | Runner kayitli, token dosyasi |
| Gun 6 | Gun 5 sonu (kalite kapisi, yayin paketi) | SonarQube projesi ve token, iki hedef container ayakta |
| Gun 7 | Gun 6 sonu (ansible, vault) | Hedef container'lar ayakta (Gun 6 labi icin) |
| Gun 8 | Gun 7 sonu (k8s manifestleri) | k3s ayakta, uygulama dagitilmis |
| Gun 9 | Gun 8 sonu (helm chart) | Helm release kurulu |
| Gun 10 | Gun 9 sonu (guvenlik, surumler, konfig repo) | Cluster'da uygulama calisiyor, Argo CD kurulu |

Gun 10'a yetisen katilimci icin **konfigurasyon deposu** ayri bir istisnadir:
betik onu uretmez. Eksikse `lablar/gun-09/cozum/konfig-repo/` iceriğini
katilimcinin ikinci deposuna kopyalatin.

## Cozum dallari tablosu

Betik her calistirmada bir dal olusturur. Katilimci hangi daldaysa
hangi gune hazir oldugunu bilirsiniz.

| Kullanilan betik | Olusan dal | Icerdigi ciktilar |
|---|---|---|
| `gun-02-baslangic.sh` | `cozum/gun-01` | Depo, surum notlari |
| `gun-03-baslangic.sh` | `cozum/gun-02` | `api/Dockerfile`, `api/.dockerignore` |
| `gun-04-baslangic.sh` | `cozum/gun-03` | Multi-stage Dockerfile, `docker-compose.yml` |
| `gun-05-baslangic.sh` | `cozum/gun-04` | `.gitlab-ci.yml` (4 asama) |
| `gun-06-baslangic.sh` | `cozum/gun-05` | `.gitlab-ci.yml` (kalite kapisi dahil) |
| `gun-07-baslangic.sh` | `cozum/gun-06` | `ansible/` role ve playbook, deploy job'i |
| `gun-08-baslangic.sh` | `cozum/gun-07` | `k8s/` manifestleri |
| `gun-09-baslangic.sh` | `cozum/gun-08` | `helm/` chart, `k8s/` (probe, pvc, hpa, rbac, netpol), `araclar/yuk-uret.sh` |
| `gun-10-baslangic.sh` | `cozum/gun-09` | Guvenlik duzeltmeleri, `GUVENLIK-HARITASI.md`, `surumler/`, `.trivyignore`, mavi/yesil manifestleri |

Dali uzak depoya itmek isterse:

```bash
git -C ~/ctech-store push -u origin cozum/gun-04
```

Sonra `main` dalina merge edip devam edebilir:

```bash
cd ~/ctech-store
git checkout main
git merge cozum/gun-04
git push
```

## Makine durumunu hizli kurma

### Runner kaydi (Gun 4'ten sonra gerekli)

```bash
sudo gitlab-runner register \
  --non-interactive \
  --url "http://gitlab.egitim.local" \
  --token "<TOKEN>" \
  --executor "docker" \
  --docker-image "alpine:3.20" \
  --docker-network-mode "ctech-lab" \
  --docker-volumes "/var/run/docker.sock:/var/run/docker.sock" \
  --docker-extra-hosts "gitlab.egitim.local:<EGITMEN_IP>" \
  --docker-extra-hosts "registry.egitim.local:<EGITMEN_IP>" \
  --docker-extra-hosts "sonar.egitim.local:<EGITMEN_IP>" \
  --description "$(hostname)-runner"
```

### GitLab token dosyasi (dogrula.sh icin)

```bash
printf '%s' '<TOKEN>' > ~/.ctech-gitlab-token
chmod 600 ~/.ctech-gitlab-token
echo "PROJE=egitim/<KATILIMCI>-ctech-store" > ~/.ctech-lab-env
```

### k3s cluster (Gun 7'den sonra gerekli)

```bash
sudo ~/lab/lablar/gun-07/cozum/k3s-kur.sh --egitmen-ip <EGITMEN_IP>
```

### Uygulamayi cluster'a hizli dagitma

Gun 7 sonu durumu (duz manifestler):

```bash
cd ~/ctech-store
sed -i "s|KATILIMCI|<katilimci>|g" k8s/*.yaml
kubectl apply -f k8s/
kubectl -n ctech wait --for=condition=available deployment --all --timeout=300s
```

Gun 8 sonu durumu (Helm):

```bash
cd ~/ctech-store
kubectl delete -f k8s/ --ignore-not-found
helm upgrade --install ctech helm/ctech-store -n ctech --create-namespace --wait
```

## Hangi durumda ne yapilir

| Durum | Ne yapin | Sure |
|---|---|---|
| Tek lab geride | Ogle arasinda yakalatin | 10-15 dk |
| Bir gun geride | Sabah baslangic betigi | 5 dk |
| Iki gun geride | Baslangic betigi + makine durumu | 15-25 dk |
| Makinesi bozuk | `kurulum-katilimci.sh` + baslangic betigi | 30-40 dk |
| Cluster bozuk | `k3s-uninstall.sh` sonra `k3s-kur.sh` | 10 dk |

## Sinifi bekletmeme kurallari

1. **Sabah ilk 20 dakika mudahale zamanidir.** Dun `FAIL` alanlarla baslayin.
2. **Ders sirasinda tek kisiyle 2 dakikadan fazla ugrasmayin.**
   Baslangic betigini calistirtip devam edin.
3. **Yakalatma bir ceza degildir.** "Bu betik tam bunun icin var" deyin.
   Katilimcinin geride kaldigini hissetmesi ogrenmeyi durdurur.
4. **Ayni yerde uc kisi takildiysa durun.** Sorun katilimcida degil,
   anlatimda ya da ortamdadir.
5. **Gun sonunda herkes `dogrula.sh` calistirmali.** Bu, ertesi sabahki
   mudahale listenizdir.

## Cok geride kalan katilimci icin plan

Iki gunden fazla geride kalan bir katilimci teknik olarak yakalanabilir
ama ogrenme acisindan kaybeder. Su secenekleri degerlendirin:

- **Es calisma:** Yetisen bir katilimciyla eslestirin, tek makinede
  birlikte calissinlar. Ikisi de kazanir.
- **Odak daraltma:** Gunun dort labindan ikisini atlatip diger ikisine
  odaklanmasini saglayin. Hangi ikisinin atlanabilecegi
  `egitmen/zamanlama.md` icindeki kisaltma tablosunda.
- **Kayit:** Atlanan lablari egitim sonrasi kendi basina yapmasi icin
  lab kitapciklari yeterlidir; `dogrula.sh` kendi kendini kontrol etmesini saglar.


## Kasitli tuzaklar ve yakalama

Bu paket bilerek bazi aciklar birakir. Yakalama betigi onlari **o gunun
sonuna kadar korur**:

| Tuzak | Hangi gune kadar duruyor | Hangi gunde duzeliyor |
|---|---|---|
| `PAYMENT_API_KEY` kodda gomulu | Gun 9 baslangicina kadar | Gun 9 Modul 4 |
| `lodash 4.17.20` CVE'si | Gun 9 baslangicina kadar | Gun 9 Modul 4 |
| `products/search` SQL injection | Gun 9 baslangicina kadar | Gun 9 Modul 4 |
| Veri tabani `emptyDir` uzerinde | Gun 8 baslangicina kadar | Gun 8 Modul 2 |

Yani Gun 9'a yetisen katilimci **hala gomulu anahtari olan bir depo** alir
ve onu kendisi bulur. Gun 10'a yetisen temiz depo alir.

Bu bilerek boyledir; yakalama betigi acigi erken kapatirsa o gunun labinin
anlami kalmaz.

## Yakalama sonrasi kontrol

Yakalama betigi bittiginde katilimciya o gunun onceki gununu dogrulattirin:

```bash
# Gun 8'e yetisen katilimci
KATILIMCI=katilimci07 ~/lab/lablar/gun-08/gun-08-baslangic.sh
~/lab/lablar/gun-07/dogrula.sh      # onceki gun yesil mi
```

Kirmizi kalan kontroller varsa bunlar **makine durumu** eksikleridir
(cluster ayakta degil, uygulama dagitilmamis gibi). Depo icerigi degildir;
betik onlari halletmez.
