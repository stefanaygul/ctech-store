# Degisken onceligi

Ayni degisken birden fazla yerde tanimlanabilir; kazanan, merdivende en ustte
olandir. Tam liste 22 basamak; derste isinize yarayacak sekiz basamak, alttan
uste:

| Sira | Nerede | Ornek | Ne zaman |
|---|---|---|---|
| 1 (en alt) | role `defaults/main.yml` | `site_port: 80` | Role'un "kimse bir sey demezse" degeri; ezilmesi beklenir |
| 2 | `group_vars/all.yml` | `site_port: 80` | Butun envanter icin ortak |
| 3 | `group_vars/<grup>.yml` | `web.yml: site_port: 8080` | Gruba ozel. Dinamik envanterde grup adi Role etiketinden gelir; dosya adi onunla ayni olmali (`web.yml`) |
| 4 | `host_vars/<sunucu>.yml` | `web-01.yml: site_port: 9090` | Tek sunucu. En sik tuzak: unutulmus istisna |
| 5 | play `vars:` | playbook icinde | O play'e ozel |
| 6 | role `vars/main.yml` | `nginx_paket: nginx` | Role'un ic sabitleri. **Envanter bunu ezemez** |
| 7 | task `vars:` / `set_fact` / `register` | gorev icinde | Calisma aninda uretilen |
| 8 (en ust) | komut satiri `-e` | `-e site_port=7070` | Her seyi ezer. Deneme ve acil durum icin |

## Ezberlemek yerine iki kural

1. **Daha ozel olan kazanir.** all < grup < sunucu.
2. **`-e` her seyi ezer.** Komut satiri son sozdur.

## Bu kurulumda olculen (Demo 6)

`site_port` uc yerde: `group_vars/all.yml` (80), `group_vars/web.yml` (8080),
`host_vars/web-01.yml` (9090).

```
ansible-playbook demolar/degisken-yazdir.yml
    msg: web-01 icin site_port = 9090
    msg: web-02 icin site_port = 8080

ansible-playbook demolar/degisken-yazdir.yml -e site_port=7070
    msg: web-01 icin site_port = 7070
    msg: web-02 icin site_port = 7070
```

## Teshis komutu

```bash
ansible-inventory --host web-01     # cozulmus butun degiskenler
grep -rn site_port inventory/       # hangi dosyalarda tanimli
```

Ilk komut atolye senaryo-2'yi bir dakikada cozer. Dinamik envanterde de
calisir: `ansible-inventory -i inventory/dinamik.aws_ec2.yml --host web-01`.

## defaults ile vars farki (role icinde)

`defaults/main.yml`: kullanicinin degistirmesi beklenen dugmeler; envanter ezer.
`vars/main.yml`: role'un dogru calismasi icin gereken sabitler; envanter ezemez.
Port, site adi, upstream listesi defaults'a; paket adi, servis adi, dizin
yollari vars'a.
