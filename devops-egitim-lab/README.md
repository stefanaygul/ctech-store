# DevOps Egitimi - Lab Paketi

10 gunluk, gunde 6 saatlik kurumsal DevOps egitiminin lab materyalleri.
Mufredattaki **40 modulun her birine bir lab**, tek bir ornek uygulama,
yedi egitmen demosu, hazir bozuk senaryolar ve calistirarak dogrulayan
betikler.

Bu paket egitimin **lab katmanidir**. Anlatim ve slaytlar egitmendedir;
buradaki metinler ders anlatmaz, katilimcinin elleriyle yapacagi isi
tarif eder.

Modul-lab eslesmesi ve sureler: [`LAB-HARITASI.md`](LAB-HARITASI.md)

## Sabitlenen parametreler

| Parametre | Deger |
|---|---|
| Uygulama dili ve catisi | Node.js 20 + Express |
| Build araci | npm |
| Git ve CI platformu | GitLab CE (self-hosted) + GitLab Container Registry |
| Kubernetes dagitimi | k3s (tek dugum, katilimci makinesinde) |
| Katilimci sayisi | 12 |
| Katilimci basina makine | 1 x Ubuntu 24.04, 4 vCPU / 8 GB / 80 GB |
| Ansible hedef sunucusu | 2 adet, systemd calistiran container ile simule |
| Internet erisimi | Var; kisitli ortam icin on cekme listesi hazir |
| Ortak servisler | Tek bir egitmen sunucusunda |
| Hitap | Siz |

Node.js secilme nedeni: k3s, izleme yigini ve imaj build isleri ayni
8 GB makinede calisiyor. JVM tabanli bir yigin bu butceye sigmaz.

## Dizin yapisi

```
devops-egitim-lab/
  README.md                    # bu dosya
  LAB-HARITASI.md              # 40 modul - 40 lab eslesmesi, sureler, kontrol sayilari
  MUFREDAT-BOSLUK-ANALIZI.md   # ilk teslimin eksikleri ve nasil kapatildigi
  TESLIM-RAPORU.md             # ne dogrulandi, ne dogrulanamadi, kaynak hesabi, riskler
  ortam/
    00-on-kosullar.md          # makine, ag, port ve erisim gereksinimleri
    kurulum-ortak.sh           # egitmen sunucusu: GitLab, registry, SonarQube
    kurulum-katilimci.sh       # katilimci makinesi hazirligi
    dogrula-ortam.sh           # kurulumun eksiksiz oldugunu kanitlar
    temizlik.sh                # gun basi / egitim sonu sifirlama
    on-cekme-listesi.txt       # onceden cekilecek container imajlari
    ansible-hedef/             # systemd calistiran hedef sunucu imaji
  uygulama/                    # ornek uygulama (katilimci deposunun tohumu)
    api/  web/  db/
  lablar/
    gun-baslangic.sh           # ortak yakalama betigi
    gun-01/ ... gun-10/
      OKUBENI.md               # gunun modul-lab tablosu ve akis onerisi
      LAB-1-*.md ... LAB-4-*.md   # modul basina bir lab
      demo/                    # egitmen demolari (bazi gunlerde)
      dogrula.sh               # modul indeksli, calistirarak kontrol
      cozum/                   # gun sonu tam calisir hal (yakalama icin)
      gun-NN-baslangic.sh      # o gunun baslangic durumu
  senaryolar/
    bozuk-pipeline/            # Gun 4 - 4 vaka
    kalite-kapisi/             # Gun 5 - kapiyi kiran hazir degisiklik
    bozuk-manifest/            # Gun 7 - 5 vaka
    olay-senaryosu/            # Gun 10 - hata enjeksiyonu
  egitmen/
    zamanlama.md               # lab sureleri ve tampon plani
    sik-takilinan-noktalar.md  # her lab icin beklenen hatalar
    yetismeyen-katilimci.md    # geride kalani yakalatma
    cozum-dallari.md           # hangi gun hangi cozum dali
```

## Ornek uygulama: Ctech Store

Egitim boyunca tek bir uygulama kullanilir. Katilimci uygulamayi ogrenmez;
cevresindeki araclarla ugrasir.

| Servis | Ne yapar |
|---|---|
| `api` | REST servisi: urun listeleme, urun ekleme, siparis olusturma |
| `web` | Statik arayuz, API'yi cagirir (nginx) |
| `postgres` | Veri tabani |
| `redis` | Onbellek |

Uygulamada **bilerek** bulunan 11 madde:

| # | Ne | Nerede | Hangi lab |
|---|---|---|---|
| 1 | Iki belirgin kod kokusu (uzun/karmasik metot, kopyalanmis blok) | `orders.js`, `products.js` | Gun 5 M2-M3, Gun 9 M4 |
| 2 | SQL injection acigi (tek uc noktada) | `products.js` arama uc noktasi | Gun 5 M2, Gun 9 M4 |
| 3 | CVE'si olan eski kutuphane (`lodash 4.17.20`) | `package.json` | Gun 3 M4, Gun 9 M4 |
| 4 | Repoya bilincli konmus sahte API anahtari | `config.js` | Gun 9 M4 |
| 5 | Dusuk ama sifir olmayan coverage (yaklasik %39) | `test/` | Gun 5 M1 |
| 6 | Kolayca kirilabilen unit test (KDV orani) | `pricing.test.js` | Gun 5 M1 |
| 7 | Farkli davranan `/health` ve `/ready` | `routes/health.js` | Gun 8 M1 |
| 8 | `/metrics` uc noktasi (sayac, hata, histogram) | `metrics.js` | Gun 10 M3 |
| 9 | Correlation id uretimi ve loglara yazilmasi | `correlation.js`, `logger.js` | Gun 10 M2 |
| 10 | Ortam degiskeniyle acilabilen hata enjeksiyonu | `chaos.js` | Gun 9 M1, Gun 10 M2 |
| 11 | Yavas acilis modu (`SLOW_START_SECONDS`) | `config.js`, `routes/health.js` | Gun 8 M1 |

Uc surum hazirdir:

| Surum | Durum | Kullanim |
|---|---|---|
| `v1` | Calisir, mavi tema | Baslangic |
| `v2` | Calisir, yesil tema ve rozet | Rolling update'te fark gorulsun |
| `v3-bozuk` | Acilir ama `/ready` asla READY donmez | Rollback ve duman testi labi |

Surum gecisi: `surumler/surum-uygula.sh v2`

## Kurulum sirasi

Egitimden **bir gun once** tamamlayin. Ayrintilar: `ortam/00-on-kosullar.md`

```bash
# 1) Egitmen sunucusunda (GitLab, registry, SonarQube)
sudo ./ortam/kurulum-ortak.sh --katilimci-sayisi 12

# 2) Her katilimci makinesinde
sudo ./ortam/kurulum-katilimci.sh --egitmen-ip <EGITMEN_IP> --katilimci katilimci01

# 3) Her katilimci makinesinde kanit al
./ortam/dogrula-ortam.sh --rol katilimci --egitmen-ip <EGITMEN_IP>
```

Ucuncu adim cikis kodu 0 vermeden egitime baslamayin.

## Gunluk akis

| Gun | Konu | Gun sonu ciktisi |
|---|---|---|
| 1 | Deger akisi, Git, surum yonetimi | Etiketlenmis, surumlenmis depo |
| 2 | Container temelleri, imaj uretimi | Best practice'e uygun imaj |
| 3 | Multi-stage, compose, registry, tarama | Optimize ve taranmis imajlar |
| 4 | CI: runner, pipeline, hata ayiklama | Her push'ta calisan pipeline |
| 5 | Test, statik analiz, kalite kapisi | Kapidan gecmeyen kod cikamiyor |
| 6 | Ansible ile yapilandirma ve dagitim | On kontrollu, geri alabilen dagitim |
| 7 | Kubernetes: cluster, workload, ag, teshis | Cluster'da calisan, disa acik uygulama |
| 8 | Konfigurasyon, kaynak, guvenlik, Helm | Uretime hazir, paketlenmis uygulama |
| 9 | Dagitim stratejileri, GitOps, DevSecOps | Guvenlik gomulu GitOps hatti |
| 10 | Log, olay, metrik, alarm | Gozlemlenebilir sistem |

Her gunde 4 modul, her modulde bir lab vardir.

Her gunun tablosu ve akis onerisi `lablar/gun-NN/OKUBENI.md` dosyasindadir;
lab metinleri `lablar/gun-NN/LAB-M-*.md` olarak modul basina ayrilmistir.

## Dogrulama betikleri

Her gun icin bir betik vardir ve **gercekten calistirarak** kontrol eder:
dosya var mi diye bakmakla yetinmez, imaji build eder, uygulamayi ayaga
kaldirir, uc noktaya istek atar, playbook'u iki kez calistirir.

```bash
~/lab/lablar/gun-03/dogrula.sh       # gunun tum modulleri
~/lab/lablar/gun-03/dogrula.sh 3     # sadece Modul 3
```

Toplam 333 kontrol. Gun bazinda dagilim `LAB-HARITASI.md` icindedir.

Cikti bicimi:

```
[PASS] Imaj build edilebiliyor
[PASS] Imaj root olmayan kullanici ile calisiyor (uid 100)
[FAIL] Imaj boyutu 355MB - 300 MB hedefinin ustunde, multi-stage eksik olabilir
[PASS] Registry'ye push edilmis

3/4 kontrol gecti
```

Cikis kodu: hepsi gectiyse 0, degilse 1.

Gun 4'ten sonraki betikler GitLab API'sini kullanir; bunun icin
`~/.ctech-gitlab-token` ve `~/.ctech-lab-env` dosyalari gerekir
(Gun 4 Modul 2 labinda olusturulur).

Betikler `KUBECTL` ve `HELM` ortam degiskenlerini destekler; birden fazla
cluster'in oldugu bir makinede context'i acikca vermek icin:

```bash
KUBECTL="kubectl --context egitim" ~/lab/lablar/gun-08/dogrula.sh
```

## Yetismeyen katilimci

```bash
KATILIMCI=katilimci07 ~/lab/lablar/gun-05/gun-05-baslangic.sh
```

Depoyu Gun 4 sonundaki hale getirir ve `cozum/gun-04` dalina gecer.
Ayrintilar: `egitmen/yetismeyen-katilimci.md`

## Bozuk senaryolar

| Senaryo | Gun | Vaka | Katilimci dosyasi | Egitmen cozumu |
|---|---|---|---|---|
| Bozuk pipeline | 4 | 4 | `senaryolar/bozuk-pipeline/OKUBENI.md` | `cozumler/vaka-*.md` |
| Kaliteyi kiran degisiklik | 5 | 1 | `senaryolar/kalite-kapisi/uygula.sh` | - |
| Bozuk manifest | 7 | 5 | `senaryolar/bozuk-manifest/OKUBENI.md` | `cozumler/vaka-*.md` |
| Olay senaryosu | 10 | 1 | `senaryolar/olay-senaryosu/OKUBENI.md` | `cozum.md` |

Egitmen cozum dosyalarini katilimcilara acmayin. Her cozum dosyasi
**tek cumlelik teshis** ile baslar; ipucu vermeniz gerektiginde
oradan okuyun.

## Temizlik

```bash
./ortam/temizlik.sh --gun-basi                       # gunluk sifirlama
./ortam/temizlik.sh --egitim-sonu                    # her seyi kaldir
./ortam/temizlik.sh --egitim-sonu --imajlari-da-sil  # imajlari da sil
```

Egitim sonunda `ortam/.olusan-sifreler.txt` dosyasini elle silin.

## Egitmen dokumanlari

| Dosya | Ne icin |
|---|---|
| `egitmen/zamanlama.md` | Gunluk iskelet, beklemeli adimlar, tampon plani |
| `egitmen/sik-takilinan-noktalar.md` | Her lab icin beklenen hatalar ve mudahale |
| `egitmen/yetismeyen-katilimci.md` | Geride kalani sinifi bekletmeden yakalatma |
| `egitmen/cozum-dallari.md` | Gunluk cikti tablosu ve dal eslesmesi |

Egitim sirasinda `sik-takilinan-noktalar.md` dosyasini acik tutun.

## Teslim raporu

`TESLIM-RAPORU.md` dosyasi su dort soruyu yanitlar:

- 40 labin her biri icin: ne dogrulandi, nasil dogrulandi, ne dogrulanamadi
- Egitimden once egitmenin yapmasi gereken isler (zaman cizelgesiyle)
- Toplam kaynak hesabi (katilimci basina CPU, RAM, disk dagilimi)
- Riskli gordugum sekiz nokta, tampon sureleri ve onlemleri

Egitimi ilk kez verecekseniz once bu dosyayi okuyun.
