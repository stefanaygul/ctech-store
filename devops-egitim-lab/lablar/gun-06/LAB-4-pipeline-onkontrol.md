# Gün 6 · Modül 4 — Pipeline entegrasyonu ve ön kontrol
## Lab: Ön kontrol, dağıtım ve duman testi aşamaları

**Süre:** 40 dk · **Ön koşul:** Modül 3 labı (çalışan role, Vault, `serial`)

### Modülden hatırlayın

- **Ön kontrol (pre-check)** dağıtımdan önce çalışır ve hiçbir şey değiştirmez. Amacı, dağıtımın *başlamaması* gereken durumu erken yakalamak.
- **Duman testi (smoke test)** dağıtımdan sonra çalışır ve "servis ayakta" değil "iş akışı çalışıyor" sorusuna cevap verir.
- **`block` / `rescue` / `always`** playbook'ta hata yakalamadır: `block` işi yapar, `rescue` patlarsa devreye girer, `always` her durumda çalışır.
- **Otomatik geri alma** duman testi düştüğünde önceki sürüme dönmektir. Bunu insana bırakırsanız gece 03:00'te olmaz.
- **CI'daki envanter farklıdır**: job container'ı hedeflere farklı adres ve portla erişir.

### Ne yapacaksınız

Dağıtımı pipeline'a bağlayacaksınız. Playbook'a ön kontrol ve duman testi
ekleyecek, bozuk bir sürüm dağıtıp otomatik geri almanın çalıştığını
kanıtlayacaksınız.

### Başlamadan önce

```bash
cd ~/ctech-store/ansible && ansible-playbook site.yml -e ctech_release=v2
```

`changed=0` görmelisiniz.

### Adımlar

#### 1. Ön kontrolü yazın

`site.yml` içine, `roles:` bloğundan **önce** bir `pre_tasks:` bloğu ekleyin.
Kontrol edecekleri:

| # | Kontrol | Modül | Neden |
|---|---|---|---|
| 1 | Yayın paketi kontrol makinesinde var mı | `stat` + `delegate_to: localhost` | Yoksa dağıtım anlamsız |
| 2 | Kök dosya sisteminde en az 1 GB boş alan | `command: df` + `assert` | Disk dolu sunucuya yayın açmak servisi öldürür |
| 3 | Veri tabanına TCP erişimi | `wait_for` | Uygulama açılamayacaksa dağıtmayın |
| 4 | Redis'e TCP erişimi | `wait_for` | Aynı |

Her göreve `tags: [pre]` ekleyin — bu bloğu tek başına çalıştırabilmek için.

Salt okunur olan görevlere `check_mode: false` ekleyin. Eklemezseniz
`--check` modunda atlanırlar ve ön kontrol *hiçbir şeyi kontrol etmez*.
Bu, sessizce yanlış çalışan bir ön kontrol demektir — en tehlikeli türü.

Disk kontrolü için ipucu (`ansible_mounts` fact'i container hedeflerinde
kökü listelemez, o yüzden doğrudan ölçün):

```yaml
    - name: Kok dosya sisteminde bos alani olc
      ansible.builtin.command: df -B1 --output=avail /
      register: disk_bos
      changed_when: false
      check_mode: false
      tags: [pre]

    - name: Diskte en az 1 GB bos alan olmali
      ansible.builtin.assert:
        that:
          - (disk_bos.stdout_lines[1] | trim | int) > 1073741824
        fail_msg: "Kok dosya sisteminde 1 GB'dan az yer var"
      tags: [pre]
```

Redis URL'inden host ve portu ayırmak için:

```yaml
        host: "{{ ctech_redis_url | regex_replace('^redis://([^:]+):([0-9]+)$', '\1') }}"
        port: "{{ ctech_redis_url | regex_replace('^redis://([^:]+):([0-9]+)$', '\2') }}"
```

Çalıştırın:

```bash
ansible-playbook site.yml -e ctech_release=v2 --tags pre --check
```

Dört kontrolün de `ok` olduğunu görmelisiniz.

#### 2. Ön kontrolün gerçekten kontrol ettiğini kanıtlayın

Veri tabanını ağdan koparın:

```bash
docker network disconnect ctech-lab ctech-db
ansible-playbook site.yml -e ctech_release=v2 --tags pre --check
```

Beklenen:

```
fatal: [app1]: FAILED! => 
    msg: Timeout when waiting for ctech-db:5432
```

Geri bağlayın:

```bash
docker network connect --alias ctech-db ctech-lab ctech-db
ansible-playbook site.yml -e ctech_release=v2 --tags pre --check
```

**Çalışma kâğıdına yazın:** Bu kontrol olmasaydı dağıtım nerede patlardı ve
o noktada sunucunun durumu ne olurdu?

#### 3. Drift raporunu çalıştırın

Ortam dosyası görevine `tags: [konfig]` ekleyin. Sonra app1'e elle müdahale
edin ve raporu alın:

```bash
ansible app1 -m shell -a "sed -i 's/^LOG_LEVEL=info/LOG_LEVEL=debug/' /etc/ctech/api.env" --become
ansible-playbook site.yml -e ctech_release=v2 --tags konfig --check --diff
```

Beklenen — app1'de fark, app2'de temiz:

```
-LOG_LEVEL=debug
+LOG_LEVEL=info
...
app1  : ok=2  changed=1
app2  : ok=2  changed=0
```

Hiçbir şey değiştirilmedi, yalnızca rapor alındı. Gerçekten düzeltmek için
`--check` olmadan çalıştırın:

```bash
ansible-playbook site.yml -e ctech_release=v2 --tags konfig --diff
```

#### 4. Duman testi ve otomatik geri almayı ekleyin

Role'ünüzü yeniden yapılandıracaksınız. Hedef yapı:

```
tasks/main.yml
├── 1. Hazirlik gorevleri            (her zaman calisir)
├── 2. Mevcut "current" hedefini oku  (geri alma icin, dagitimdan ONCE)
└── 3. block:
        dagitim gorevleri
        flush_handlers
        duman testi 1: /health  200 mu
        duman testi 2: /ready   READY mi
        duman testi 3: /api/products bos mu degil mi
    rescue:
        onceki surume geri don
        servisi yeniden baslat
        saglik kontrolu
        fail: neden geri alindigini soyle
    always:
        current gercekte neyi gosteriyor, yazdir
```

**Kritik nokta:** önceki sürümü `block`'tan **önce** okumalısınız. Symlink
değiştikten sonra eski değeri sorabileceğiniz bir yer kalmaz.

```yaml
- name: Su an calisan surumu oku
  ansible.builtin.stat:
    path: "{{ ctech_base_dir }}/current"
  register: mevcut_link
  check_mode: false

- name: Onceki surumu hatirla
  ansible.builtin.set_fact:
    onceki_surum: "{{ mevcut_link.stat.lnk_target | default('', true) }}"
```

Üçüncü duman testi neden ürün listesine bakıyor? Çünkü `/health` yalnızca
"süreç ayakta" der. Veri tabanı bağlantısı kopuk ya da sorgu bozuksa
`/health` yine `200` döner. Duman testi **iş akışını** sınamalıdır:

```yaml
    - name: Duman testi 3/3 - is akisi gercekten calisiyor mu
      ansible.builtin.uri:
        url: "http://127.0.0.1:{{ ctech_port }}/api/products?limit=1"
        return_content: true
      register: duman_urun
      failed_when:
        - duman_urun.status != 200 or (duman_urun.content | from_json).get('items', []) | length < 1
      check_mode: false
```

`rescue` bloğunda ilk görev, geri alınacak bir sürüm olup olmadığını
kontrol etmeli. İlk kurulumda önceki sürüm yoktur; o zaman geri alma
değil, net bir hata mesajı vermek gerekir:

```yaml
    - name: Geri alinacak bir onceki surum var mi
      ansible.builtin.fail:
        msg: >-
          Dagitim basarisiz ve geri alinacak onceki surum yok.
          Hedef {{ inventory_hostname }} elle incelenmeli.
      when: onceki_surum | length == 0
```

Çalıştırın ve sağlam sürümün geçtiğini görün:

```bash
ansible-playbook site.yml -e ctech_release=v3
```

#### 5. Bozuk bir sürüm dağıtıp geri almayı kanıtlayın

Ürün listesini bozun:

```bash
cd ~/ctech-store
cp api/src/routes/products.js /tmp/products.js.yedek
```

`api/src/routes/products.js` dosyasında `router.get('/', ...)` satırının
hemen altına bir satır ekleyin ki liste hep boş dönsün:

```js
  return res.json({ source: 'database', items: [] }); // BILEREK BOZUK
```

Paketi yeniden üretin ve dağıtın:

```bash
cd ~/ctech-store/api && npm ci --omit=dev
tar --sort=name --mtime='UTC 2020-01-01' --owner=0 --group=0 --numeric-owner \
  -czf ~/ctech-store/ansible/artifact/ctech-api.tar.gz package.json src node_modules
cd ~/ctech-store/ansible
ansible-playbook site.yml -e ctech_release=v4
```

Beklenen çıktı:

```
TASK [ctech_app : Duman testi 3/3 - is akisi gercekten calisiyor mu] ***
fatal: [app1]: FAILED! => ...

TASK [ctech_app : current bagini onceki surume geri al] ***
changed: [app1]

TASK [ctech_app : Dagitim basarisiz, onceki surume donuldu] ***
    msg: 'app1: v4 duman testinden gecmedi. v3 surumune geri donuldu ve servis ayakta.'

TASK [ctech_app : Ozet] ***
    msg: app1 current -> v3

PLAY RECAP ***
app1  : ok=27  changed=6  failed=1  rescued=1
```

İki şeye dikkat edin:

1. **`rescued=1`** — hata yakalandı ve geri alındı.
2. **`app2` recap'te hiç yok** — `serial: 1` ve `max_fail_percentage: 0`
   sayesinde ikinci sunucuya hiç geçilmedi.

Doğrulayın:

```bash
ansible app -m command -a 'readlink /opt/ctech/current'
ansible app -m uri -a 'url=http://127.0.0.1:3000/api/products?limit=1 return_content=yes' \
  | grep -o '"name":"[^"]*"' | head -2
```

İki sunucu da `v3`'te ve gerçek ürün döndürüyor. Bozuk sürüm üretime hiç
ulaşmadı.

Kodu geri alın:

```bash
cp /tmp/products.js.yedek ~/ctech-store/api/src/routes/products.js
```

**Çalışma kâğıdına yazın:** Duman testi yalnızca `/health` baksaydı bu
bozuk sürüm ne olurdu?

#### 6. CI envanterini yazın

Pipeline job'ı bir container içinde çalışır ve hedeflere `127.0.0.1:2201`
üzerinden değil, Docker ağı üzerinden container adıyla erişir.

`inventory-ci.ini` yazın. Farklar:

| | `inventory.ini` | `inventory-ci.ini` |
|---|---|---|
| Host | `127.0.0.1` | `ctech-app1`, `ctech-app2` |
| Port | `2201`, `2202` | `22` |
| Anahtar | `~/.ssh/ctech_lab` | `~/.ssh/id_ed25519` |

#### 7. Sırları GitLab'a tanıtın

**Settings > CI/CD > Variables** altında iki değişken:

| Key | Type | Değer | Bayraklar |
|---|---|---|---|
| `DEPLOY_SSH_KEY` | File | `~/.ssh/ctech_lab` içeriği (özel anahtar) | Protected |
| `ANSIBLE_VAULT_PASS` | File | `.vault-pass` içeriği | Protected, Masked |

Özel anahtarın içeriğini almak için:

```bash
cat ~/.ssh/ctech_lab
```

> Bu anahtar yalnızca lab ortamı içindir. Üretimde dağıtım anahtarı ayrı
> üretilir, yalnızca dağıtım kullanıcısına yetkilendirilir ve düzenli
> olarak döndürülür.

#### 8. Dağıtım aşamasını ekleyin

`.gitlab-ci.yml` içine `deploy` stage'i ve `deploy:sunucu` job'ı ekleyin.
İskelet:

```yaml
deploy:sunucu:
  stage: deploy
  image: alpine/ansible:2.18.1
  needs:
    - paketle:yayin
  rules:
    - if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'
      when: manual
      allow_failure: false
  environment:
    name: uygulama-sunuculari
  script:
    # 1) anahtar ve vault parolasini yerine koy
    # 2) paketi ansible/artifact/ altina kopyala
    # 3) --tags pre --check      : on kontrol
    # 4) --tags konfig --check --diff : drift raporu (|| true)
    # 5) tam dagitim
  after_script:
    - rm -f /tmp/.vault-pass ~/.ssh/id_ed25519
```

Dikkat edilecekler:

- Yayın kimliği olarak `$CI_COMMIT_SHORT_SHA` kullanın. Hangi commit'in
  hangi sunucuda olduğu böyle izlenir.
- `when: manual` — üretime giden ilk adımda insan onayı makul bir tercihtir.
  Gün 9'da bunu GitOps'a devredeceksiniz.
- Drift raporu `|| true` ile biter; rapor bilgilendirmedir, dağıtımı
  engellemez.
- `after_script` her durumda çalışır; sırları job container'ında bırakmayın.

#### 9. Çalıştırın ve doğrulayın

```bash
cd ~/ctech-store
git add ansible/ .gitlab-ci.yml
git commit -m "feat(cd): pipeline'dan ansible ile dagitim, on kontrol ve duman testi"
git push origin main
```

GitLab'da pipeline'ı açın, `deploy:sunucu` job'ını elle tetikleyin ve logda
şunları arayın:

1. `--- on kontrol ---` bölümünde dört kontrolün geçtiği
2. `--- drift raporu ---` bölümü
3. `PLAY [Ctech Store API dagitimi]` başlığının iki kez geçtiği (`serial: 1`)
4. `Duman testi gecti` mesajı

Sunucuda doğrulayın:

```bash
ansible app -m command -a 'readlink /opt/ctech/current'
```

Commit SHA'sını görmelisiniz.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-06/dogrula.sh 4
```

Şunlara cevap verebilmelisiniz:

1. Ön kontrole `check_mode: false` koymasaydınız ne olurdu? Neden bu sessiz bir arıza?
2. `rescue` bloğu önceki sürümü nereden biliyor? Neden `block` içinde okunamaz?
3. Duman testi 3, testleri 1 ve 2'nin yakalayamadığı hangi arızayı yakalar?
4. `serial: 1` olmasaydı bozuk sürüm dağıtımında kaç sunucu düşerdi?
5. `when: manual` yerine otomatik yapsanız, hangi ek güvence gerekirdi?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| CI'da `UNREACHABLE` | `inventory-ci.ini` kullanmadınız ya da runner `ctech-lab` ağında değil |
| CI'da `Decryption failed` | `ANSIBLE_VAULT_PASS` değişkeni File tipinde değil ya da sonunda fazladan satır sonu var |
| `Permission denied (publickey)` | Anahtar dosyası izni 600 değil |
| Geri alma çalışmıyor, `onceki_surum` boş | `stat` görevini `block` içine koydunuz |
| `rescued=0` ama iş patladı | Duman testi `block` dışında kaldı |
| Ön kontrol her şeye `ok` diyor | `check_mode: false` eksik; `--check` görevleri atlıyor |

### Bitirdiyseniz

**Gün sonu çıktısı:** Pipeline üzerinden tetiklenen, ön kontrol yapan, duman
testi çalıştıran ve başarısızlıkta otomatik geri alan bir dağıtım akışınız
var. Yarın aynı uygulamayı Kubernetes'e taşıyacaksınız.

Erken bitirdiyseniz: `deploy:sunucu` job'ının sonuna, dağıtılan sürümü
GitLab ortam sayfasına yazan bir adım ekleyin
(`environment.deployment_tier` ve `environment.url` alanlarına bakın).
