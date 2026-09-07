# Gün 4 · Modül 4 — Pipeline sorun giderme
## Lab: Dört bozuk pipeline üzerinde teşhis (senaryo)

**Süre:** 45 dk · **Ön koşul:** Lab 3

### Modülden hatırlayın

Hata sınıflandırması, nereye bakacağınızı belirler:

| Sınıf | Sorun nerede | İlk bakılacak yer |
|---|---|---|
| Kod kaynaklı | Depodaki kodda | Job'un komut çıktısı |
| Pipeline konfigürasyonu | `.gitlab-ci.yml` içinde | Job'lar arası geçiş, artifact, `needs` |
| Araç uyumsuzluğu | Job image'i ile yerel ortam arasında | Sürüm satırları |
| Altyapı | Runner, disk, ağ, registry | Runner durumu, `df -h`, ağ erişimi |

- Log okuma disiplini: **sondan başa** okuyun. İlk kırmızı satır çoğu zaman
  gerçek sebep değildir.
- Altyapı hatalarının imzası **tutarsızlıktır**: aynı commit bazen geçer,
  bazen geçmez.

### Ne yapacaksınız

Dört bozuk pipeline vakasını teşhis edeceksiniz. Amaç düzeltmek değil,
**önce sınıfı doğru söylemek**. Sınıfı bilirseniz nereye bakacağınızı da bilirsiniz.

### Başlamadan önce

```bash
cd ~/ctech-store
git status --short
cat ~/lab/senaryolar/bozuk-pipeline/OKUBENI.md
```

Çalışma ağacı temiz olmalı; vaka betiği kirli ağaçta çalışmaz.

### Adımlar

#### 1. Teşhis akışını ezberleyin (3 dk)

Her vaka için sırayla üç soruyu yanıtlayın:

1. Hata hangi job'da, hangi komutta çıktı?
2. Aynı komut yerel makinede çalışıyor mu?
3. Bir önceki başarılı pipeline'dan bu yana ne değişti?

Cevaplar sınıfı verir.

#### 2. Vaka 1: kod kaynaklı (10 dk)

```bash
~/lab/senaryolar/bozuk-pipeline/uygula.sh --vaka 1 --repo ~/ctech-store
git add -A && git commit -m "vaka 1" && git push
```

Pipeline'ı izleyin. `test:birim` job'unun log'unu açın.

Jest'in "Jest encountered an unexpected token" bloğu 20 satırlık genel bir
tavsiye metnidir. Katılımcıların çoğu burada Babel yapılandırması aramaya
başlar. Asıl bilgi o metnin **altındaki** `Details:` bloğundadır.

Beklenen log örneği: `~/lab/senaryolar/bozuk-pipeline/vaka-1/pipeline-log.txt`

Sınıfı, tek cümlelik teşhisi ve nasıl bulduğunuzu tabloya yazın.

Düzeltin, sonra geri alın:

```bash
~/lab/senaryolar/bozuk-pipeline/uygula.sh --geri-al --repo ~/ctech-store
git add -A && git commit -m "vaka 1 geri alindi" && git push
```

#### 3. Vaka 2: pipeline konfigürasyonu (10 dk)

```bash
~/lab/senaryolar/bozuk-pipeline/uygula.sh --vaka 2 --repo ~/ctech-store
git add -A && git commit -m "vaka 2" && git push
```

Bu vakada `sh: jest: not found` görünür ve katılımcıların çoğu
`npm install jest` eklemeye çalışır. Yanlış yoldur.

**İpucu:** başarısız job'un girdisini üreten job'a bakın. O job **yeşil**
bitmiştir ama log'unda bir uyarı vardır.

Geri alın.

#### 4. Vaka 3: araç uyumsuzluğu (10 dk)

```bash
~/lab/senaryolar/bozuk-pipeline/uygula.sh --vaka 3 --repo ~/ctech-store
git add -A && git commit -m "vaka 3" && git push
```

Bu vakanın log'u nadiren rastlanacak kadar açık konuşur. Yine de sınıfı
doğru koymak için aynı komutu yerelde çalıştırıp **sürümleri
karşılaştırmanız** gerekir.

```bash
node --version
```

Geri alın.

#### 5. Vaka 4: altyapı (10 dk)

```bash
~/lab/senaryolar/bozuk-pipeline/uygula.sh --vaka 4 --repo ~/ctech-store
git add -A && git commit -m "vaka 4" && git push
```

Bu vaka altyapı sınıfındandır ve tek bir dosya değişikliğiyle tam olarak
canlandırılamaz. Asıl malzeme `vaka-4/pipeline-log.txt` içindeki **iki
gerçek log çıktısıdır**. Okuyup teşhis edin.

Belirti A: build başarılı, push başarısız.
Belirti B: `npm ci` uyarı veriyor ama çıkış kodu 0; job yeşil bitiyor.

İkinci belirti neden daha tehlikeli?

Geri alın ve ortamı temiz bırakın:

```bash
~/lab/senaryolar/bozuk-pipeline/uygula.sh --geri-al --repo ~/ctech-store
git add -A && git commit -m "atolye sonu: temiz hal" && git push
```

Son pipeline yeşil bitmeli.

#### 6. Bulgularınızı toplayın (2 dk)

| Vaka | Sınıf | Tek cümlelik teşhis | Nasıl buldum |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |

"Nasıl buldum" sütunu en önemlisidir.

Grupça tartışın: **bu dört vakadan hangisi pipeline'ın doğru çalıştığını
gösteriyor?**

Cevap vaka 1'dir. Pipeline bozuk değil; kodu doğru şekilde reddediyor.
Yeşil bir pipeline "her şey iyi" demek değildir; "kontroller geçti" demektir.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-04/dogrula.sh 4
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `uygula.sh` "commit edilmemiş değişiklik var" | Önceki vaka geri alınmadı | `--geri-al` çalıştırın |
| Vaka 2'de artifact hatası görünmüyor | Lab 3 adım 8'de cache'e geçildi | Betik dosyayı değiştirir; pipeline'ı yeniden tetikleyin |
| Vaka 3'te job başarılı oluyor | Runner farklı Node imajı kullanıyor | `.gitlab-ci.yml` içinde `node:18-alpine` olduğunu doğrulayın |
| Vaka 4 pipeline'ı yeşil bitiyor | Belirti B yerel olarak üretilemiyor | Log dosyasını okuyup teşhis edin |
| Pipeline hiç başlamıyor | YAML hatası | **Build > Pipeline editor > Validate** |

### Bitirdiyseniz

- Vaka 2'yi kalıcı olarak önlemek için `kur:bagimliliklar` job'unun sonuna
  artifact'in gerçekten oluştuğunu kontrol eden bir satır ekleyin.
- Vaka 3'ü önlemek için Node sürümünü tek bir değişkenden besleyin:
  ```yaml
  variables:
    NODE_IMAJ: "node:20-alpine"
  ```
- Her job'ın başına ortam bilgisi yazdıran bir `before_script` ekleyin.
  Teşhis süresini nasıl kısaltır?
- Flaky test nedir? Bu uygulamada nasıl bir test flaky olurdu?
  Karantinaya almak ne demektir, ne zaman doğru bir karardır?
- Kendi bozuk vakanızı yazın ve yan masadaki arkadaşınıza çözdürün.
  İyi bir vaka: gerçekçi, tek kök nedenli, 10 dakikada bulunabilir.
