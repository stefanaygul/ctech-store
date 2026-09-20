# Senaryo 4 - Cozum

**Belirti:** `--check` temiz (shell `skipped`). Gercek kosu ilk seferde
gecer, ikincide `mkdir: cannot create directory ... File exists`.

**Kok neden:** `ansible.builtin.shell: mkdir {{ site_kok }}/releases`. Iki
hata bir arada: check mode kabuk komutunu calistirmaz (rapor eksik); komut
idempotent degil (ikinci kosuda dizin var, mkdir hata verir).

**Tek cumle:** Check mode'un goremedigi gorev, pipeline'in check asamasinin
goremedigi hatadir.

**Duzeltilmis hal:**

```yaml
    - name: release dizini var olsun
      ansible.builtin.file:
        path: "{{ site_kok }}/releases"
        state: directory
        mode: "0755"
```

`file` check mode'u destekler: check'te "olusturulacak" der, gercekte
olusturur, ikinci kosuda `ok`.

**Sinifta vurgulanacak:** Demo 12'deki `check` job'i shell iceren playbook'ta
kor noktalidir. Check yesil = "modullerin gordugu kadariyla".
