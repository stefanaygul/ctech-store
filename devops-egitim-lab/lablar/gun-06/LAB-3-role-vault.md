# Gün 6 · Modül 3 — Role yapısı, Vault ve dağıtım
## Lab: Uygulamayı kuran role ve Vault ile sır yönetimi

**Süre:** 45 dk · **Ön koşul:** Modül 2 labı (çalışan playbook)

### Modülden hatırlayın

- **Role** bir işi yapan her şeyi tek bir standart klasör yapısında toplar: `tasks`, `handlers`, `templates`, `defaults`, `vars`, `files`.
- **`defaults/` en zayıf, `vars/` en güçlü** değişken kaynağıdır. Role'ün ayarlanabilir olması için varsayılanlar `defaults` içinde durur.
- **Template (Jinja2)** ortama göre değişen dosyaları üretir. Aynı role, farklı `group_vars` ile farklı ortamlara kurar.
- **Handler** yalnızca değişiklik olduğunda çalışır; on görevden üçü değişse bile servis bir kez yeniden başlar.
- **Ansible Vault** sırları depoda şifreli tutar. Şifreli dosya git'e girer, parola girmez.
- **`serial`** sunucuları teker teker günceller. Hepsini aynı anda güncellemek, hepsini aynı anda düşürmek demektir.

### Ne yapacaksınız

Uygulamayı hedef sunuculara kuran bir role yazacak, veri tabanı parolasını
Vault ile şifreleyecek ve dağıtımı sunucu sunucu ilerleyecek şekilde
ayarlayacaksınız.

### Başlamadan önce

```bash
cd ~/ctech-store/ansible && ansible-playbook hazirlik.yml
```

`changed=0` görmelisiniz.

### Adımlar

#### 1. Role iskeletini oluşturun

```bash
mkdir -p roles/ctech_app/{tasks,handlers,templates,defaults}
```

Yapı şöyle olacak:

```
roles/ctech_app/
├── defaults/main.yml     ayarlanabilir varsayilanlar
├── handlers/main.yml     yeniden baslatma
├── tasks/main.yml        isin kendisi
└── templates/
    ├── api.env.j2        ortam degiskenleri
    └── ctech-api.service.j2   systemd unit
```

#### 2. Yayın paketini üretin

Role'ün kuracağı bir paket lazım. Şimdilik elle üretin; Modül 4'te bunu
pipeline yapacak.

```bash
cd ~/ctech-store/api
npm ci --omit=dev
mkdir -p ~/ctech-store/ansible/artifact
tar --sort=name --mtime='UTC 2020-01-01' --owner=0 --group=0 --numeric-owner \
  -czf ~/ctech-store/ansible/artifact/ctech-api.tar.gz package.json src node_modules
cd ~/ctech-store/ansible
du -h artifact/ctech-api.tar.gz
```

Paket depoya girmemeli. `.gitignore` dosyanıza ekleyin:

```
ansible/artifact/
```

#### 3. Varsayılanları yazın

`roles/ctech_app/defaults/main.yml` içinde şu değerler olmalı. Bunlar role'ün
ayarlanabilir yüzeyidir; kullanan istediğini ezer.

| Değişken | Ne için | Örnek |
|---|---|---|
| `ctech_user`, `ctech_group` | Servis kullanıcısı | `ctech` |
| `ctech_base_dir` | Kurulum kökü | `/opt/ctech` |
| `ctech_config_dir` | Ortam dosyası dizini | `/etc/ctech` |
| `ctech_service_name` | systemd unit adı | `ctech-api` |
| `ctech_release` | Yayın kimliği | `manual` |
| `ctech_artifact` | Paket yolu (kontrol makinesinde) | `{{ playbook_dir }}/artifact/ctech-api.tar.gz` |
| `ctech_port` | Dinlenen port | `3000` |
| `ctech_db_*`, `ctech_redis_url` | Bağlantı bilgileri | — |
| `ctech_node_bin` | Node yolu | `/usr/local/bin/node` |

#### 4. Sırrı Vault'a alın

Şu an veri tabanı parolası düz metin duruyor. Değiştirin.

Önce parola dosyası (bu dosya **asla** git'e girmez):

```bash
echo 'lab-vault-parolasi' > .vault-pass
chmod 600 .vault-pass
```

`.gitignore` dosyanıza ekleyin:

```
ansible/.vault-pass
```

`group_vars/app.yml` dosyasını bir **dizine** dönüştürün:

```bash
mkdir -p group_vars/app
mv group_vars/app.yml group_vars/app/main.yml
```

`group_vars/app/vault.yml` yazın:

```yaml
---
vault_ctech_db_password: ctech
```

Şifreleyin:

```bash
ansible-vault encrypt --vault-password-file .vault-pass group_vars/app/vault.yml
head -2 group_vars/app/vault.yml
```

Beklenen:

```
$ANSIBLE_VAULT;1.1;AES256
30316566343137613734363437383234623033623734333963623366366633326363383635363433
```

`group_vars/app/main.yml` içinde parolayı şifreli değişkene bağlayın:

```yaml
# Gercek deger vault.yml icinde sifreli duruyor.
ctech_db_password: "{{ vault_ctech_db_password }}"
```

Şimdi parola olmadan çalıştırmayı deneyin:

```bash
ansible app -m ping
```

Beklenen hata:

```
[ERROR]: Attempting to decrypt but no vault secrets found.
```

`ansible.cfg` içine ekleyin ki her komutta yazmak zorunda kalmayın:

```ini
vault_password_file = .vault-pass
```

Tekrar deneyin, çalışmalı.

> **Neden `vault_` önekli ayrı değişken?** Şifreli dosyanın içine
> doğrudan `ctech_db_password` yazsaydınız, değerin nereden geldiğini
> görmek için her seferinde dosyayı çözmek gerekirdi. Bu düzende
> `main.yml` okunabilir kalır ve hangi değerin sır olduğu görünür.

#### 5. Şablonları yazın

`templates/api.env.j2` — uygulamanın ortam dosyası. Başına şu yorumu koyun,
sunucuya elle müdahale edecek kişi görsün:

```
# Bu dosya Ansible tarafindan yonetilir. Elle degistirmeyin.
```

İçinde `PORT`, `LOG_LEVEL`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`,
`DB_PASSWORD`, `REDIS_URL` değerleri `{{ }}` ile değişkenlerden gelmeli.

`templates/ctech-api.service.j2` — systemd unit. Gerekli bölümler:

```ini
[Unit]
Description=Ctech Store API
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User={{ ctech_user }}
WorkingDirectory={{ ctech_base_dir }}/current
EnvironmentFile={{ ctech_config_dir }}/api.env
ExecStart={{ ctech_node_bin }} {{ ctech_base_dir }}/current/src/index.js
Restart=always
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
```

`ExecStart` neden `current/` üzerinden geçiyor? Çünkü yayın dizini her
sürümde değişir ama unit dosyası değişmez. Sürüm geçişi tek bir symlink
değişikliğine iner — geri alma da öyle.

#### 6. Handler'ları yazın

`handlers/main.yml` içinde iki handler olmalı:

- `systemd yeniden yukle` → `ansible.builtin.systemd` ile `daemon_reload: true`
- `ctech-api yeniden baslat` → `state: restarted`

İkisi de `become: true`.

#### 7. Görevleri yazın

`roles/ctech_app/tasks/main.yml`. Sıra önemli:

| # | İş | Modül | Not |
|---|---|---|---|
| 1 | Servis kullanıcısı | `user` | Modül 2'den taşıyın |
| 2 | Dizinler (`base`, `base/releases`, `config`) | `file` + `loop` | |
| 3 | Node sürüm kontrolü | `command` + `assert` | `check_mode: false` |
| 4 | Yayın dizini `releases/{{ ctech_release }}` | `file` | |
| 5 | Paketi aç | `unarchive` | `creates:` ile idempotent yapın |
| 6 | Ortam dosyası | `template` | handler'ı `notify` edin |
| 7 | systemd unit | `template` | iki handler'ı da `notify` edin |
| 8 | `current` symlink'i | `file` + `state: link` | handler'ı `notify` edin |
| 9 | Servisi etkinleştir ve başlat | `systemd` | |
| 10 | Handler'ları şimdi çalıştır | `meta: flush_handlers` | |
| 11 | Port açılıyor mu | `wait_for` | |
| 12 | Sağlık kontrolü | `uri` + `retries`/`until` | `check_mode: false` |

**Adım 10 neden var?** Handler normalde play'in sonunda çalışır. Ama
11. ve 12. adımlar yeni sürümü test ediyor; servis henüz yeniden
başlamamışsa eski sürümü test etmiş olursunuz. `flush_handlers`
handler'ları o noktada çalıştırır.

`unarchive` şöyle idempotent olur:

```yaml
    creates: "{{ ctech_base_dir }}/releases/{{ ctech_release }}/package.json"
```

Sağlık kontrolü şöyle bekler:

```yaml
  register: saglik
  retries: 10
  delay: 3
  until: saglik.status == 200
  check_mode: false
```

#### 8. Playbook'u yazın

`site.yml`:

```yaml
---
- name: Ctech Store API dagitimi
  hosts: app
  gather_facts: true

  roles:
    - role: ctech_app
      tags: [app]
```

#### 9. Çalıştırın

```bash
ansible-playbook site.yml -e ctech_release=v1
```

Sonda sağlık kontrolünün `200` döndüğünü görmelisiniz.

#### 10. İdempotency'yi kanıtlayın

```bash
ansible-playbook site.yml -e ctech_release=v1
```

`changed=0`.

#### 11. Sunucudaki sonucu doğrulayın

```bash
ansible app -m command -a 'systemctl is-active ctech-api'
ansible app -m command -a 'readlink /opt/ctech/current'
ansible app -m uri -a 'url=http://127.0.0.1:3000/health return_content=yes' \
  | grep -o '"version":"[^"]*"'
```

Parolanın şablona gerçekten geçtiğini görün:

```bash
ansible app -m command -a 'grep DB_PASSWORD /etc/ctech/api.env' --become
```

Şifreli dosyadaki değer, hedefte düz metin olarak duruyor — çünkü uygulama
onu okumak zorunda. Vault deponuzu korur, hedef sunucuyu değil.

#### 12. Dağıtımı sunucu sunucu yapın

Şu an iki sunucu aynı anda güncelleniyor. Paketiniz bozuk olsaydı ikisi
birden düşerdi. `site.yml` içine ekleyin:

```yaml
  # Sunuculari teker teker guncelle. Biri duserse digeri hizmet vermeye
  # devam eder ve oyun (play) orada durur.
  serial: 1
  # Bir hedefte is patlarsa sonraki hedefe gecme.
  max_fail_percentage: 0
```

Yeni bir sürümle çalıştırın:

```bash
ansible-playbook site.yml -e ctech_release=v2
```

Çıktıda `PLAY [Ctech Store API dagitimi]` başlığının **iki kez** geçtiğine
dikkat edin: önce app1 için baştan sona, sonra app2 için. Tek bir play
değil, iki turlu bir play.

**Çalışma kâğıdına yazın:** Kırk sunucunuz olsa `serial` değerini kaç
yapardınız? Neyi neyle takas ediyorsunuz?

#### 13. Yayın dizin yapısını inceleyin

```bash
ansible app1 -m command -a 'ls -l /opt/ctech/releases /opt/ctech/current'
```

İki sürüm yan yana duruyor, `current` sonuncuyu gösteriyor. Geri almak,
symlink'i öncekine çevirip servisi yeniden başlatmaktan ibaret. Modül 4'te
bunu playbook otomatik yapacak.

#### 14. Commit edin

```bash
cd ~/ctech-store
git status --short          # .vault-pass ve artifact/ GORUNMEMELI
git add ansible/ .gitignore
git commit -m "feat(ansible): ctech_app role'u, vault ve kademeli dagitim"
```

`git status` çıktısında `.vault-pass` görüyorsanız `.gitignore`'unuz
yanlış yerde. Düzeltmeden commit etmeyin.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-06/dogrula.sh 3
```

Şunlara cevap verebilmelisiniz:

1. `defaults/` yerine `vars/` kullansaydınız ne kaybederdiniz?
2. `flush_handlers` olmasaydı sağlık kontrolü neyi test ederdi?
3. Vault şifreli dosyanız git'e girdi. Bu bir sızıntı mı? Parola dosyanız girseydi?
4. `serial: 1` yerine `serial: "50%"` yazsaydınız kırk sunucuda ne olurdu?
5. `current` symlink'i olmasaydı geri alma nasıl yapılırdı?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `Attempting to decrypt but no vault secrets found` | `ansible.cfg` içinde `vault_password_file` yok |
| `Decryption failed` | `.vault-pass` içeriği şifrelerken kullanılandan farklı |
| `unarchive` her çalıştırmada `changed` | `creates:` eklemediniz |
| Servis başlamıyor | `ansible app -m command -a 'journalctl -u ctech-api -n 30' --become` |
| `MODULE_NOT_FOUND` | Pakete `node_modules` koymadınız |
| Sağlık kontrolü zaman aşımı | Veri tabanı erişilemiyor; `docker ps` ile `ctech-db` bakın |
| İkinci çalıştırmada `changed=2` | Şablonlarınızda her seferinde değişen bir şey var (tarih gibi) |

### Bitirdiyseniz

Bir sonraki labda bu dağıtımı pipeline'a bağlayacak, ön kontrol ve duman
testi ekleyecek, bozuk bir sürümün otomatik geri alındığını göreceksiniz.

Erken bitirdiyseniz: `roles/ctech_app/tasks/main.yml` içine eski yayınları
temizleyen bir görev ekleyin — son üç sürüm kalsın, gerisi silinsin.
`find` ile yapabilirsiniz ama idempotent olmasına dikkat edin.
