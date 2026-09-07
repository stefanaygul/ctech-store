# Gün 6 · Modül 1 — IaC kavramı ve Ansible temelleri
## Lab: Envanter tanımlama ve ad-hoc komutlar

**Süre:** 30 dk · **Ön koşul:** Gün 5 tamamlanmış, iki hedef sunucu ayakta

### Modülden hatırlayın

- **Configuration drift**: sunucular zamanla birbirinden ayrışır. Sorun ayrışmanın olması değil, *görülmemesi*.
- **Ansible agentless'tır**: hedefe önceden bir şey kurmazsınız. SSH ve Python yeter. Devraldığınız bir sunucu parkında ilk gün çalışır.
- **Terraform altyapıyı yaratır, Ansible içini yapılandırır.** Sunucu yoksa Terraform; sunucu var ama içi boşsa Ansible.
- **Envanter** hangi sunucuya, hangi kullanıcıyla, hangi anahtarla bağlanılacağını söyler. Ansible'ın dünya görüşü budur.
- **Ad-hoc komut** playbook yazmadan tek seferlik iş yapar. Keşif ve teşhis için, kalıcı yapılandırma için değil.

### Ne yapacaksınız

Önce eğitmenin çalıştırdığı drift demosunu izleyeceksiniz. Sonra iki hedef
sunucuyu tanımlayan bir envanter yazıp ad-hoc komutlarla bu sunucular
hakkında bilgi toplayacak, aradaki farkı kendiniz bulacaksınız.

### Başlamadan önce

```bash
docker ps --format '{{.Names}}\t{{.Status}}' | grep ctech-app
```

Beklenen:

```
ctech-app1	Up 3 minutes
ctech-app2	Up 3 minutes
```

Görmüyorsanız:

```bash
~/lab/ortam/kurulum-katilimci.sh --sadece-ansible-hedef
```

### Adımlar

#### 1. Drift demosunu izleyin

Eğitmen çalıştırır, siz kendi makinenizde de çalıştırabilirsiniz:

```bash
~/lab/lablar/gun-06/demo/01-yapilandirma-kaymasi.sh
```

Betik app1'e elle bir müdahale yapar ve iki sunucunun artık aynı olmadığını
gösterir. Dördüncü bölümde Ansible henüz envanteriniz olmadığı için
çalışmayacak; bu labın sonunda dönüp tekrar çalıştıracaksınız.

**Çalışma kâğıdına yazın:** Sizin ortamınızda "kimsenin hatırlamadığı elle
müdahale" nerede birikiyor?

#### 2. Ansible dizinini açın

```bash
cd ~/ctech-store
mkdir -p ansible/group_vars
cd ansible
```

#### 3. Envanteri yazın

`inventory.ini` dosyasını **siz** oluşturun. Gerekenler:

- `app` adında bir grup
- İçinde `app1` ve `app2`
- İkisi de `127.0.0.1` üzerinde, sırasıyla `2201` ve `2202` portunda
- Bağlanacak kullanıcı: `deploy`
- Özel anahtar: `~/.ssh/ctech_lab`

INI biçiminde bir grup şöyle açılır ve grup değişkenleri şöyle verilir:

```ini
[grupadi]
sunucuadi ansible_host=... ansible_port=...

[grupadi:vars]
ansible_user=...
```

Host anahtarı doğrulaması için şu satıra ihtiyacınız olacak, aynen ekleyin:

```ini
ansible_ssh_common_args=-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
```

> Bu satır yalnızca lab ortamı içindir. Üretimde host key doğrulaması
> kapatılmaz; bilinen anahtarlar `known_hosts` dosyasına önceden konur.

#### 4. Ansible ayar dosyasını yazın

`ansible.cfg`:

```ini
[defaults]
inventory = inventory.ini
host_key_checking = False
retry_files_enabled = False
callback_result_format = yaml
interpreter_python = /usr/bin/python3
deprecation_warnings = False

[ssh_connection]
pipelining = True
```

`callback_result_format = yaml` çıktıyı okunabilir yapar; varsayılan tek
satırlık JSON'dur ve hata ayıklaması zordur.

#### 5. Envanterin doğru okunduğunu görün

```bash
ansible-inventory --list --yaml
```

`app` grubunda iki host görmelisiniz. Göremiyorsanız `ansible.cfg` yanlış
dizinde ya da `inventory` satırı hatalı.

#### 6. Bağlantıyı doğrulayın

```bash
ansible app -m ping
```

Beklenen:

```
app1 | SUCCESS => 
    changed: false
    ping: pong
app2 | SUCCESS => 
    ...
```

`ping` modülü ICMP değildir; SSH ile bağlanıp uzakta Python çalıştırabildiğini
kanıtlar. Ansible'ın ihtiyaç duyduğu tek şeyin bu olduğunu gösterir.

`UNREACHABLE` alıyorsanız port, kullanıcı veya anahtar yolu yanlıştır. Ham
SSH ile deneyin:

```bash
ssh -i ~/.ssh/ctech_lab -p 2201 deploy@127.0.0.1 hostname
```

#### 7. Gerçek bilgi toplayın

```bash
ansible app -m setup -a 'filter=ansible_distribution*'
```

Ansible her çalıştırmada hedeften **fact** toplar. Playbook'larda
`{{ ansible_distribution }}` gibi değişkenler buradan gelir.

Kaç fact toplandığını görün:

```bash
ansible app1 -m setup | grep -c ':'
```

#### 8. Drift'i kendiniz bulun

Demo app1'e iki müdahale bıraktı. Bulun:

```bash
ansible app -m command -a 'grep -c . /etc/security/limits.conf'
ansible app -m command -a 'ls /etc/sysctl.d/'
```

İki sunucunun çıktısı farklı olmalı.

**Çalışma kâğıdına yazın:** Bu farkı bulmak için önce *nereye bakacağınızı*
bilmeniz gerekti. Üç yüz sunucuda bu yöntem neden çalışmaz?

#### 9. Ad-hoc ile bir iş yapın

```bash
ansible app -m file -a 'path=/tmp/ctech-deneme state=directory mode=0755'
```

İkisi de `CHANGED` döner. **Aynı komutu tekrar çalıştırın:**

```bash
ansible app -m file -a 'path=/tmp/ctech-deneme state=directory mode=0755'
```

Bu sefer `SUCCESS` ve `changed: false`. Modül, istenen durumu tarif eder;
durum zaten sağlanmışsa hiçbir şey yapmaz. **İdempotency** budur.

Farkı `command` modülüyle karşılaştırın:

```bash
ansible app -m command -a 'mkdir -p /tmp/ctech-deneme2'
ansible app -m command -a 'mkdir -p /tmp/ctech-deneme2'
```

İkisi de `CHANGED` der. `command` ne yaptığını bilmez, sadece çalıştırır.

**Çıkarım:** Ansible'da `command`/`shell` son çaredir. Bir modül varsa modül
kullanılır, çünkü modül idempotent'tir.

#### 10. Yetki yükselterek komut çalıştırın

```bash
ansible app -m command -a 'id' 
ansible app -m command -a 'id' --become
```

İlki `deploy`, ikincisi `root` döner. `--become` sudo'ya karşılık gelir.

#### 11. İşi geri alın

```bash
ansible app -m file -a 'path=/tmp/ctech-deneme state=absent' --become
ansible app -m file -a 'path=/tmp/ctech-deneme2 state=absent' --become
```

#### 12. Demoyu tekrar çalıştırın

```bash
ANSIBLE_DIZIN=~/ctech-store/ansible ~/lab/lablar/gun-06/demo/01-yapilandirma-kaymasi.sh
```

Bu sefer dördüncü bölüm çalışacak: tek komutla bütün envanterdeki fark
raporlanıyor.

#### 13. Commit edin

```bash
cd ~/ctech-store
git add ansible/
git commit -m "feat(ansible): envanter ve ansible ayarlari"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-06/dogrula.sh 1
```

Şunlara cevap verebilmelisiniz:

1. Ansible'ın hedefe agent kurmaması hangi somut durumda avantaj sağlar?
2. `ping` modülü ICMP paketi göndermiyorsa ne kanıtlıyor?
3. `file` modülü ikinci çalıştırmada neden `changed: false` dedi, `command` neden demedi?
4. Terraform yerine Ansible'ı seçtiğiniz bir iş, Ansible yerine Terraform'u seçtiğiniz bir iş söyleyin.

### Takılırsanız

| Belirti | Sebep |
|---|---|
| `UNREACHABLE ... Permission denied` | Anahtar yolu yanlış ya da `ansible_user` `deploy` değil |
| `UNREACHABLE ... Connection refused` | Hedef container ayakta değil, `docker ps` ile bakın |
| `ansible-inventory` boş liste | `ansible.cfg` başka dizinde; `cd ~/ctech-store/ansible` |
| `command not found: ansible` | `pipx install ansible` ya da kurulum betiğini çalıştırın |
| Türkçe karakterli host adı hatası | Envanterde yalnızca ASCII kullanın |

### Bitirdiyseniz

Bir sonraki labda bu envanteri kullanan ilk playbook'u yazacaksınız.

Erken bitirdiyseniz: `ansible app -m setup` çıktısını inceleyin ve
`ansible_memtotal_mb`, `ansible_processor_vcpus`, `ansible_default_ipv4.address`
değerlerini bulun. Bunları Modül 4'te kapasite ön kontrolünde kullanacağız.
