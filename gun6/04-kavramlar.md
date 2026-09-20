# Gun 6 - kavramlar, kisa kisa

Her baslik: ne, neden var, derste nerede. Slayt aciklamasi degil; ekranda
bir seyi gosterirken yanina soyleyeceginiz iki cumle.

## Infrastructure as Code

Sunucuyu, agi, guvenlik grubunu tiklayarak degil dosyayla tanimlamak.
Dosya git'te durur: kim, ne zaman, neyi degistirdi bellidir; ayni dosya ayni
sonucu uretir; silmek de yaratmak kadar kolaydir. Gunun omurgasi: Terraform
yaratir, Ansible icini yapilandirir, Terraform siler.

## Terraform

**Provider:** Terraform'un bir bulutla konusmasini saglayan eklenti
(`hashicorp/aws`). `terraform init` onu indirir. Surum sabitlenir ki ekipte
herkes ayni motoru kullansin.

**plan / apply / destroy:** `plan` "ne yapacagim"i soyler, hicbir seye
dokunmaz. `apply` onu yapar. `destroy` tersini. Aradaki fark hesabi (`+`,
`~`, `-`) Terraform'un asil degeri: bir merge request'e koyulabilen,
okunabilir bir degisiklik listesi.

**State:** Terraform'un "ne var" defteri (`terraform.tfstate`). Kaynak
kimlikleri, ozellikler, bagimliliklar. Terraform bir kaynagi bu defterden
tanir; defter kaybolursa kaynaklar yetim kalir. Ekipte remote backend + kilit.

**for_each:** Tek kaynak blogundan bir haritanin her elemani icin bir kaynak.
Uc sunucu icin uc blok kopyalamak yerine `for_each = var.sunucular`.
Dorduncu sunucu haritaya bir satir.

**Tag:** Kaynaga yapistirilan etiket (`Role = web`). Bugun ikinci isi var:
Ansible dinamik envanteri bu etiketi grup olarak okuyor. Iki arac
arasindaki sozlesme bir kelime.

**Sinir:** Terraform paket kurmaz, servis yonetmez. Provisioner ile
yaptirilabilir ama state disinda kalir; "son care". O is Ansible'in.

## Ansible - temel model

**Agentsiz:** Hedefte ajan yok; SSH ve Python yeter. Ansible her kosuda
modulu hedefe kopyalar, calistirir, siler. Kontrol makinesi sizin laptop.

**Envanter:** "Kim nerede, ne icin" haritasi. Sunucular ve gruplar
(`web`, `db`). Statik: elle yazilan dosya. Dinamik: bir eklenti buluttan
okur; gruplar etiketlerden gelir. Demo 3 statik, Demo 9 dinamik.

**Modul:** Tek bir isi yapan, durumu bilen yapi tasi (`apt`, `file`,
`template`, `service`). "Sunu yap" degil, "su durumda ol" der. Tam ad uc
parcali: `ansible.builtin.file`.

**Playbook, play, task:** Playbook bir YAML dosyasi; icinde play'ler
("su gruba sunlari yap"); play icinde task'lar (her biri bir modul cagrisi).

**Idempotency:** Kac kez calistirirsan calistir ayni sonuc, ve ikinci
kosuda "degismedi" (`ok`) diyebilmek. Modullerin dogal ozelligi, `shell`in
degil. Gunun ilk ve en onemli kavrami; `changed` ile `ok` ayrimi.

**Fact:** Ansible'in hedeften topladigi bilgiler (IP, dagitim, bellek,
disk). `gather_facts` ile gelir; sablonda ve kontrollerde kullanilir.

## Degiskenler

**Katmanlar:** `group_vars/all.yml` (herkes) < `group_vars/<grup>.yml` <
`host_vars/<sunucu>.yml` < `-e` (komut satiri). Daha ozel olan kazanir;
`-e` her seyi ezer. Teshis: `ansible-inventory --host <sunucu>`.

**defaults vs vars (role icinde):** defaults = kullanicinin degistirmesi
beklenen dugmeler, envanter ezer. vars = role'un ic sabitleri, envanter
ezemez.

## Sablon ve handler

**Template (Jinja2):** Yapilandirma dosyasi elle yazilmaz, degiskenlerden
uretilir. `{{ site_port }}`, `{% for %}` dongusu, fact'ler. Dosya envanterin
bir izdusumu olur.

**Handler + notify:** "Bu dosya degistiyse servisi yeniden baslat." Handler
tanimlanir, gorev `notify` ile cagirir; yalnizca degisiklik olunca, play
sonunda, bir kez calisir. `notify` unutulursa dosya degisir, servis fark
etmez - sessiz hata.

## Role

Playbook'un dizin yapisina dokulmus hali: `tasks/`, `handlers/`,
`templates/`, `defaults/`, `vars/`, `meta/`. Paylasilabilir, test edilebilir,
baska playbook'lardan cagrilabilir. Playbook "ne yapilacagini" degil "hangi
role'un uygulanacagini" soyler.

## Galaxy

Ansible'in paket deposu ve komut satiri araci (`ansible-galaxy`). Iki isi:

- **Iskelet uretmek:** `ansible-galaxy role init <ad>` standart dizin
  yapisini acar. Elle mkdir degil; baskasinin role'unu acinca nereye
  bakacaginizi bilmeniz icin standart.
- **Icerik cekmek:** Cekirdek kucuk tutulur; AWS, Docker, Kubernetes gibi
  seyler **collection** olarak gelir (`amazon.aws`). `requirements.yml`
  surumleriyle listeler, `ansible-galaxy collection install -r` kurar. Yeni
  makine, yeni ekip uyesi, pipeline: ayni komut, ayni surumler. Demo 9'da
  dinamik envanter icin gercek ihtiyac.

Kural: cekmeden once oku (sudo ile ne yapiyor?), surumu sabitle.

## Vault

Repoda parola tutmanin yolu: dosya sifreli (`ansible-vault encrypt`),
parola dosyasi repoda degil. `vars.yml`'de `db_parola: "{{ vault_db_parola }}"`
dolayli tanimi: grep sizi dogru yere getirir. Pipeline'da parola File tipi
CI degiskeni.

## Molecule

Role icin test cercevesi. Gecici bir container yaratir, role'u uygular,
**ikinci kez uygular** (idempotence - `changed` varsa test kalir), `verify.yml`
ile sonucu dogrular (dosya var mi, izin, servis, health), container'i siler.
Demo 1'de elle yaptigimiz "iki kez kostur" kontrolunun otomatigi. Uc dosya:
`molecule.yml` (nerede), `converge.yml` (ne uygulanacak), `verify.yml`
(nasil dogrulanacak).

## ansible-lint

Playbook'u calistirmadan okuyan kontrol: isimsiz gorev, `shell` yerine
modul, eski sozdizimi, eksik `changed_when`. Stil polisi degil: isimsiz gorev
logda anlasilmaz, `shell` check mode'da atlanir. Pipeline'in ilk asamasi.

## Check mode ve diff

`--check`: hicbir seyi degistirmez, ne degisecegini raporlar. `--diff`:
dosya farkini gosterir. Terraform `plan`in Ansible'daki en yakin karsiligi -
ama eksik: `shell`/`command` gorevleri atlanir, rapor onlari icermez.

## Kademeli deployment

`serial: 1` - sunuculari teker teker. `max_fail_percentage: 0` - biri
kalirsa dur. `pre_tasks` trafikten cek, `post_tasks` saglik kontrolu bekle
(`until`/`retries`). "started" ile "hazir" ayni sey degil; bir sonraki
sunucuya gecmeden bu ucun cevap vermesi sart.

## Pre-check

Deployment'tan once `assert` ile kosullar: disk, bellek, port, sertifika.
Kalirsa play durur, mesaj "ne, kacta, esik ne" der. Pipeline'da deploy
asamasinin onundeki kapi.

## Pipeline

Ansible'i GitLab CI'a almak: `lint` -> `check` -> `pre-check` -> `deploy`
(manuel). Onceki asama kirmiziysa sonraki hic olusmaz. SSH anahtari CI
degiskeni; runner hedeflere erisebilmeli.

## Gunun cumlesi

Terraform "ne var", Ansible "icinde ne calisiyor". Birincisi farki hesaplar
(plan), ikincisi durumu tutturur (idempotency). Ikisi bir etiketle
konusur (`Role`). Gun sonunda `destroy`: kod duruyor, sunucu gidiyor;
yarin aynisi bir komut.
