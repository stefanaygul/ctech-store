# Senaryo 1 - Cozum

**Belirti:** Her kosuda `changed=4`; ikinci ve ucuncu kosuda da.

**Kok neden:** Dort gorev de `shell`. Kabuk komutu bir sey degistirip
degistirmedigini Ansible'a soyleyemez; Ansible her kosuyu "degisti" sayar.
Komutlarin icindeki `||` ve `-p` gercekte tekrarlanabilir olsa da raporlama
yanlis.

**Tek cumle:** Idempotency "iki kez calisinca bozulmasin" degil, "ikinci kez
calisinca degismedigini soyleyebilsin" demektir.

**Duzeltilmis hal** (modullerle):

```yaml
    - name: site dizini var olsun
      ansible.builtin.file:
        path: "{{ site_kok }}"
        state: directory
        mode: "0755"

    - name: motd uyarisi bulunsun
      ansible.builtin.lineinfile:
        path: /etc/motd
        line: "Bu sunucu Ansible ile yonetiliyor"
        create: true

    - name: nginx kurulu olsun
      ansible.builtin.apt:
        name: nginx
        state: present
        update_cache: true
        cache_valid_time: 3600

    - name: nginx calisiyor olsun
      ansible.builtin.service:
        name: nginx
        state: started
```

Ikinci kosu: `changed=0`. shell kacinilmazsa: `demolar/01-shell-dogru.yml`
(`register` + `changed_when` + `failed_when`).

**Sinifta vurgulanacak:** Yanlis `changed`in bedeli: handler'lar her kosuda
tetiklenir, servisler bosuna yeniden baslar, "ne degisti" cevapsiz kalir.
