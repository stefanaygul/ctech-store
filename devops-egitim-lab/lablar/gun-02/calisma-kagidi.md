# Gün 2 — Çalışma kâğıdı

Ad: ______________________  Tarih: ____________

Bu kâğıdı `~/gun-02-calisma-kagidi.md` olarak kopyalayın ve doldurun.
Doğrulama betiği bu dosyanın var olduğunu kontrol eder.

```bash
cp ~/lab/moduller/gun-02/calisma-kagidi.md ~/gun-02-calisma-kagidi.md
```

---

## Modül 1 — Container nedir

### Görev 1: Kendi kök dosya sistemim

| Soru | Cevap |
|---|---|
| Hangi imajı kullandım | |
| Kaç üst düzey dizin çıktı | |
| Toplam boyut (`du -sh`) | |

### Görev 2: Yalnızca UTS namespace

`unshare --uts` içinde `ps aux` ne gösterdi?

```
```

Neden? (Tek cümle.)

```
```

### Görev 3: PID namespace

| Soru | Cevap |
|---|---|
| `echo $$` ne yazdı | |
| Bu sayı neden anlamlı | |
| `--mount-proc` kaldırınca `ps aux` ne gösterdi | |
| Sebebi ne | |

### Görev 4: Mini container

Yazdığım komut:

```bash

```

| Kontrol | Host | Container |
|---|---|---|
| Dağıtım | | |
| Görünen süreç sayısı | | |
| IP adresi sayısı | | |

### Görev 5: cgroup ile bellek sınırı

| Ölçüm | Değer |
|---|---|
| Koyduğum limit | |
| Ayırmayı denediğim miktar | |
| Çıkış kodu | |
| `memory.events` → `oom_kill` | |

Bu çıkış kodunu bu eğitimde başka nerede göreceğiz?

```
```

---

## Modül 2 — Docker CLI

### Görev 1: Veri kalıcılığı

**Volume'suz** container silinip yeniden oluşturulunca aldığım hata (birebir):

```
```

**Named volume ile** aynı test sonucu:

```
```

Volume host'ta nerede duruyor?

```
```

### Görev 2: Teşhis komutları

| Komut | Ne söyledi | İşe yaradı mı |
|---|---|---|
| `docker ps -a` | | |
| `docker logs` | | |
| `docker inspect` | | |

Cevabı hangi komut verdi?

```
```

### Görev 3: İki container'ı konuşturma

| Deneme | Sonuç |
|---|---|
| Kendi ağımda `redis-cli -h onbellek ping` | |
| Ağ vermeden aynı komut | |

Farkın sebebi:

```
```

---

## Modül 3 — Dockerfile yazımı

### Görev 1: Verdiğim kararlar

| TODO | Kararım | Neden |
|---|---|---|
| 1 · Temel imaj | | |
| 3 · Önce kopyalanan dosyalar | | |
| 4 · npm bayrağı | | |
| 7 · CMD biçimi | | |

### Görev 2: Sinyal testi

| Ölçüm | Değerim |
|---|---|
| PID 1 hangi süreç | |
| `docker stop` süresi | |
| Çıkış kodu | |
| Log'da temiz kapanma satırı var mı | |

Çıkış kodunuz 0 değilse ne değiştirdiniz?

```
```

### Görev 3: Önbellek davranışı

| Değişiklik | `npm ci` katmanı |
|---|---|
| Kaynak kodda değişiklik | CACHED / yeniden çalıştı |
| package.json'da değişiklik | CACHED / yeniden çalıştı |

Dockerfile'daki satır sırası bunu nasıl etkiliyor?

```
```

---

## Modül 4 — Best practice

### Ölçüm tablosu

| Ölçü | v1 (Modül 3 sonu) | v2 (Modül 4 sonu) |
|---|---|---|
| İmaj boyutu | | |
| Katman sayısı | | |
| Build bağlamı boyutu | | |
| Çalışan kullanıcı | | |
| Sağlık durumu | | |

### HEALTHCHECK'i bozunca

Portu 3999 yapınca bir dakika sonra durum ne oldu?

```
```

### Sonuç cümlesi

Boyut düştü mü? Düşmediyse bu modülün kazancı neydi?

```
```

---

## Gün sonu

Bugün öğrendiğim ve şaşırdığım tek şey:

```
```

Hâlâ net olmayan bir konu:

```
```
