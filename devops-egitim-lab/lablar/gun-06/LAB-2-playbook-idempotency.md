# Gün 6 · Modül 2 — Playbook yazımı
## Lab: Sunucuyu hazırlayan playbook ve idempotency kanıtı

**Süre:** 40 dk · **Ön koşul:** Modül 1 labı (envanter çalışıyor)

### Modülden hatırlayın

- **Playbook** kalıcı, versiyonlanan, gözden geçirilebilir yapılandırmadır. Ad-hoc komut ise tek seferliktir.
- **İdempotency** aynı playbook'un ikinci çalıştırmasının hiçbir şey değiştirmemesidir. `changed=0` bir hedeftir, tesadüf değil.
- **`--check`** hiçbir şey değiştirmeden ne olacağını söyler. **`--diff`** dosya farkını gösterir. İkisi birlikte drift raporudur.
- **Handler** yalnızca bir görev gerçekten değiştiğinde tetiklenir ve play sonunda bir kez çalışır. "Değişti mi? O zaman yeniden başlat" mantığı.
- **Değişken önceliği** vardır: `-e` en güçlüdür, `group_vars` ondan zayıf, role `defaults` en zayıf.

### Ne yapacaksınız

Hedef sunucuları uygulamaya hazırlayan bir playbook yazacak, aynı playbook'u
iki kez çalıştırıp ikincisinde hiçbir şeyin değişmediğini kanıtlayacaksınız.
Sonra bilerek idempotent olmayan bir görev ekleyip farkı göreceksiniz.

### Başlamadan önce

```bash
cd ~/ctech-store/ansible && ansible app -m ping
```

İki `SUCCESS` görmelisiniz.

### Adımlar

#### 1. İlk playbook'u yazın

`hazirlik.yml` dosyasını **siz** yazın. Yapması gerekenler:

| # | İş | Kullanılacak modül |
|---|---|---|
| 1 | `ctech` adında sistem kullanıcısı, kabuğu `/usr/sbin/nologin` | `ansible.builtin.user` |
| 2 | `/opt/ctech` ve `/etc/ctech` dizinleri, sahibi `ctech` | `ansible.builtin.file` |
| 3 | Hedefte Node.js sürümünü oku | `ansible.builtin.command` |
| 4 | Sürüm 20 veya üstü değilse dur | `ansible.builtin.assert` |

Playbook iskeleti:

```yaml
---
- name: Ctech sunucu hazirligi
  hosts: app
  become: true
  gather_facts: true

  tasks:
    - name: ...
      ansible.builtin.user:
        ...
```

İpuçları:

- Sistem kullanıcısı için `system: true`, ev dizini oluşturmamak için `create_home: false`.
- Birden fazla dizin için `loop:` kullanın, aynı görevi kopyalamayın.
- `command` modülü her çalıştırmada `changed` der. Bilgi okuyorsanız `changed_when: false` ekleyin.
- Okuduğunuz değeri sonraki görevde kullanmak için `register:` ile bir değişkene alın.

`assert` şöyle kullanılır:

```yaml
- name: Node.js surumu en az 20 olmali
  ansible.builtin.assert:
    that:
      - node_surum.stdout is match('^v(2[0-9]|[3-9][0-9])\.')
    fail_msg: "Node.js 20+ gerekli, bulunan: {{ node_surum.stdout }}"
    success_msg: "Surum uygun: {{ node_surum.stdout }}"
```

#### 2. Önce ne yapacağını görün

```bash
ansible-playbook hazirlik.yml --check --diff
```

Hiçbir değişiklik yapılmaz, yapılacaklar listelenir.

**Muhtemelen bir hata alacaksınız:** `assert` görevi boş bir değerle patlar.
Sebebi şu: `--check` modunda `command` modülü **atlanır**, dolayısıyla
`node_surum.stdout` diye bir şey yoktur.

Salt okunur bir komuta `check_mode: false` eklemek doğru çözümdür:

```yaml
- name: Node.js calisma zamani var mi
  ansible.builtin.command: node --version
  register: node_surum
  changed_when: false
  check_mode: false      # okuma yapiyor, --check modunda da calismali
```

Ekleyin ve tekrar deneyin. Bu ayrıntı Modül 4'te ön kontrol aşamasını
yazarken tekrar karşınıza çıkacak.

#### 3. Gerçekten çalıştırın

```bash
ansible-playbook hazirlik.yml
```

Sonda `PLAY RECAP` satırındaki `changed` sayısını **not edin**.

#### 4. İdempotency'yi kanıtlayın

```bash
ansible-playbook hazirlik.yml
```

Beklenen:

```
app1  : ok=6  changed=0  unreachable=0  failed=0
app2  : ok=6  changed=0  unreachable=0  failed=0
```

`changed=0` görmelisiniz. Görmüyorsanız hangi görevin hâlâ `changed`
dediğini bulun; büyük ihtimalle `command` ya da `shell` kullandığınız
bir yerdir.

**Çalışma kâğıdına yazın:** `changed=0` neden sadece estetik bir hedef değil?
Gece 03:00'te otomatik çalışan bir playbook'ta ne anlama gelir?

#### 5. İdempotent olmayan bir görev ekleyin ve farkı görün

Playbook'un sonuna ekleyin:

```yaml
    - name: Kotu ornek - her seferinde satir ekler
      ansible.builtin.shell: echo "calisti $(date +%s)" >> /tmp/ctech-kayit.log
```

Üç kez çalıştırın:

```bash
ansible-playbook hazirlik.yml
ansible-playbook hazirlik.yml
ansible-playbook hazirlik.yml
ansible app -m command -a 'wc -l /tmp/ctech-kayit.log'
```

Üç satır. Her çalıştırma dosyayı büyüttü ve her seferinde `changed` dedi.

Şimdi aynı işi idempotent yapın — görevi şununla değiştirin:

```yaml
    - name: Iyi ornek - satir yoksa ekler
      ansible.builtin.lineinfile:
        path: /tmp/ctech-kayit.log
        line: "ctech tarafindan yonetiliyor"
        create: true
        mode: "0644"
```

```bash
ansible-playbook hazirlik.yml
ansible-playbook hazirlik.yml
ansible app -m command -a 'wc -l /tmp/ctech-kayit.log'
```

İkinci çalıştırma `changed=0`.

Deneyi temizleyin:

```bash
ansible app -m file -a 'path=/tmp/ctech-kayit.log state=absent' --become
```

Ve `lineinfile` görevini playbook'tan silin.

#### 6. Değişken önceliğini görün

`group_vars/app.yml` oluşturun:

```yaml
ctech_log_level: info
```

Playbook'a bir görev ekleyin:

```yaml
    - name: Log seviyesi
      ansible.builtin.debug:
        msg: "log seviyesi = {{ ctech_log_level }}"
```

İki kez çalıştırın ve çıktıyı karşılaştırın:

```bash
ansible-playbook hazirlik.yml | grep "log seviyesi"
ansible-playbook hazirlik.yml -e ctech_log_level=debug | grep "log seviyesi"
```

İlkinde `info`, ikincisinde `debug` görmelisiniz.

`-e` ile verilen değer `group_vars`'ı ezer. Öncelik sırası, zayıftan güçlüye:

| Sıra | Kaynak | Nerede kullanılır |
|---|---|---|
| 1 | role `defaults/main.yml` | Role'ün makul varsayılanı |
| 2 | `group_vars/<grup>.yml` | Ortama özgü değer |
| 3 | `host_vars/<host>.yml` | Tek sunucuya özgü istisna |
| 4 | playbook `vars:` | O playbook'a özgü |
| 5 | `-e` (extra vars) | Tek seferlik, en güçlü |

**Kural:** role `defaults` her zaman en zayıf olmalı ki kullanan ezebilsin.
Role içinde `vars/` kullanırsanız ezilemez hale gelir; bunu bilerek yapın.

#### 7. Etiket ekleyin

Kullanıcı ve dizin görevlerine `tags: [hazirlik]`, sürüm kontrolü
görevlerine `tags: [kontrol]` ekleyin. Sonra:

```bash
ansible-playbook hazirlik.yml --tags kontrol
ansible-playbook hazirlik.yml --list-tags
```

Yalnızca kontrol görevleri çalışır. Modül 4'te pipeline'daki ön kontrol
aşaması tam olarak bunu kullanacak.

#### 8. Commit edin

```bash
cd ~/ctech-store
git add ansible/
git commit -m "feat(ansible): sunucu hazirlik playbook'u"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-06/dogrula.sh 2
```

Şunlara cevap verebilmelisiniz:

1. `--check` modunda `command` modülü neden atlanır ve bu ne zaman sorun olur?
2. `shell: echo >> dosya` ile `lineinfile` arasındaki fark nedir?
3. `-e` ile verilen bir değişkeni `group_vars` ezebilir mi?
4. Playbook'unuz `changed=0` diyorsa, sunucunun istenen durumda olduğundan emin olabilir misiniz? Hangi durumda olamazsınız?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `assert` boş değerle patlıyor | `--check` modunda `command` atlandı; `check_mode: false` ekleyin |
| İkinci çalıştırma da `changed` | `command`/`shell` kullandınız, `changed_when` yok ya da modül karşılığı var |
| `Permission denied` dizin yaratırken | Görevde `become: true` yok |
| `The task includes an option with an undefined variable` | `register` ettiğiniz değişkeni yanlış yazdınız |
| YAML hatası: `mapping values are not allowed` | Değerde iki nokta var; tırnak içine alın |

### Bitirdiyseniz

Bir sonraki labda bu playbook'u yeniden kullanılabilir bir **role**'e
dönüştürecek ve veri tabanı parolasını Vault ile şifreleyeceksiniz.

Erken bitirdiyseniz: `ansible-playbook hazirlik.yml --start-at-task "Dizinler olustur"`
deneyin. Uzun bir playbook'ta hata ayıklarken çok işinize yarar.
