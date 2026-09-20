# Senaryo 3 - Cozum

**Belirti:** `site_port` degisti, `site yapilandirmasi` `changed`, dosya
guncel; nginx eski portu dinliyor. "RUNNING HANDLER" satiri yok.

**Kok neden:** `handlers:` altinda `nginx yeniden baslat` tanimli ama
template gorevinde `notify` yok. Handler tanimlanmakla calismaz; cagrilmasi
gerekir.

**Tek cumle:** Dosyayi degistirmek ile servise haber vermek iki ayri istir;
`notify` ikincisi.

**Duzeltilmis hal:**

```yaml
    - name: site yapilandirmasi
      ansible.builtin.template:
        src: templates/nginx-site.conf.j2
        dest: "/etc/nginx/sites-available/{{ site_adi }}.conf"
        mode: "0644"
      notify: nginx yeniden baslat      # KRITIK: eksik olan satir bu
```

`site etkin` gorevine de ayni satir. Ikinci kosuda `RUNNING HANDLER [nginx
yeniden baslat]` gorunur, yeni port cevap verir.

**Sinifta vurgulanacak:** Sessiz hata: playbook yesil, dosya dogru, servis
yanlis. Teshis: `changed` gorevlerin altinda handler satiri var mi.
