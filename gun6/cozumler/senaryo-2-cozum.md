# Senaryo 2 - Cozum

**Belirti:** web-02 gecer, web-01 assert ile duser: "8080 yerine 9090".
`group_vars/web.yml` 8080 diyor.

**Kok neden:** `inventory/host_vars/web-01.yml` icinde `site_port: 9090`.
host_vars, group_vars'i ezer; merdivende ustte.

**Tek cumle:** Bir degiskenin degeri dosyada yazan degil, merdivende en ustte
yazan degerdir.

**Teshis komutu** - ogrenciye en cok kazandiracak sey:

```bash
ansible-inventory -i inventory/hosts.yml --host web-01     # cozulmus degiskenler
grep -rn site_port inventory/                              # nerede tanimli
```

**Duzeltilmis hal:** `host_vars/web-01.yml`'den satiri silin - ya da web-01
gercekten farkli dinleyecekse dosyaya *neden* diye yorum yazin. Hata deger
degil, gerekcesiz istisna.

**Sinifta vurgulanacak:** `degisken-onceligi.md`. Iki kural: daha ozel olan
kazanir (host > grup > all), `-e` her seyi ezer.
