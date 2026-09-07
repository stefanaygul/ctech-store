# Gün 1 · Modül 3 — Versioning ve dependency management
## Lab: SemVer, Conventional Commits ve lock dosyası

**Süre:** 35 dk · **Ön koşul:** Lab 2

> **Bu lab tamamen yereldir.** Etiketleme, Conventional Commits, sürüm
> önerisi aracı ve lock dosyası deneyi hiçbir sunucu istemez. Yalnızca
> `git push` satırları bir uzak depo ister; onlar da yerel bir bare repo
> ile çalışır (Lab 2'deki "Eğitim GitLab'ı olmadan" bölümü).

### Modülden hatırlayın

- SemVer: `MAJOR.MINOR.PATCH`. Kırıcı değişiklik MAJOR, yeni özellik MINOR,
  düzeltme PATCH artırır.
- Conventional Commits, commit mesajını makine okunur hale getirir:
  `feat:`, `fix:`, `docs:`, `chore:`, sonuna `!` kırıcı demektir.
- Lock dosyası, kurulacak sürümleri **tam** olarak sabitler. `package.json`
  aralık yazar, lock tek bir sürüm yazar.
- Doğrudan yazdığınız her bağımlılık, arkasında geçirgen (transitive)
  bağımlılıklar getirir.

### Ne yapacaksınız

Commit mesajlarından sürüm numarasına ve changelog'a giden yolu kuracaksınız.
Sonra lock dosyasının ne işe yaradığını **kırarak** göreceksiniz.

### Başlamadan önce

```bash
cd ~/ctech-store
git log --oneline | head -3
node -p "require('./api/package.json').version"
```

Beklenen çıktı (son satır):

```
1.0.0
```

### Adımlar

#### 1. İlk sürümü etiketleyin (3 dk)

Uygulamanın şu anki hâli 1.0.0. Bunu git etiketi olarak işaretleyin.

```bash
git tag -a v1.0.0 -m "ilk surum"
git push --tags
git tag -l
git show v1.0.0 --stat | head -8
```

Etiket, o commit'e verilen kalıcı bir isimdir. Dal ilerler, etiket sabit kalır.

#### 2. Conventional Commits ile üç değişiklik yapın (10 dk)

Üç ayrı commit atacaksınız. Mesaj biçimine dikkat edin.

**Bir düzeltme:**

`api/src/config.js` içinde `commandTimeoutMs` varsayılanını 500'den 800'e çekin.

```bash
git commit -am "fix(cache): redis komut zaman asimi 800 ms'ye cekildi"
```

**Bir yeni özellik:**

`SURUM-NOTLARI.md` içindeki `## Yayinlanmamis` bölümüne ekleyin:

```
- Saglik kontrolune surum bilgisi eklendi
```

```bash
git commit -am "feat(health): saglik yanitina surum bilgisi eklendi"
```

**Bir kırıcı değişiklik:**

`api/README.md` yoksa `README.md` içine, uç nokta tablosunun altına ekleyin:

```
> NOT: /api/orders yaniti artik vat alani iceriyor.
```

```bash
git commit -am "feat(orders)!: siparis yanitina vat alani eklendi

BREAKING CHANGE: siparis yaniti artik vat alani iceriyor, istemciler guncellenmeli"
```

`!` işareti ve `BREAKING CHANGE:` satırı birlikte kullanılır.

#### 3. Sürüm numarasını commit'lerden türetin (7 dk)

Elle karar vermek yerine araca sordurun:

```bash
mkdir -p araclar
cp ~/lab/lablar/gun-01/cozum/araclar/surum-onerisi.sh araclar/
chmod +x araclar/surum-onerisi.sh
./araclar/surum-onerisi.sh --changelog
```

Gerçek çıktı:

```
Aralik        : v1.0.0..HEAD
Commit sayisi : 3
Kirici        : 2
Yeni ozellik  : 2
Duzeltme      : 1

Mevcut surum  : 1.0.0
Onerilen      : 2.0.0   (kirici degisiklik var)

---------------- changelog taslagi ----------------
## v2.0.0 - 2026-09-06

### Kirici degisiklikler
- siparis yaniti artik vat alani iceriyor, istemciler guncellenmeli

### Yeni ozellikler
- [health] saglik yanitina surum bilgisi eklendi
- [orders] siparis yanitina vat alani eklendi

### Duzeltmeler
- [cache] redis komut zaman asimi 800 ms'ye cekildi
```

Betiğin içine bakın: yalnızca `git log` ve `grep` kullanıyor. Sürüm kararı
sihirli değil, commit mesajlarının doğrudan sonucu.

Sürümü uygulayın:

```bash
npm --prefix api version 2.0.0 --no-git-tag-version
git commit -am "chore(release): 2.0.0"
git tag -a v2.0.0 -m "surum 2.0.0"
git push && git push --tags
```

#### 4. Lock dosyasını kırın ve ne olduğunu görün (10 dk)

`package.json` aralık yazar, lock tek sürüm yazar. İkisi çeliştiğinde ne olur?

Önce şu anki durumu görün:

```bash
cd api
python3 -c "import json;print('package.json:', json.load(open('package.json'))['dependencies']['express'])"
python3 -c "import json;print('lock        :', json.load(open('package-lock.json'))['packages']['node_modules/express']['version'])"
```

Şimdi çelişki yaratın:

```bash
npm pkg set dependencies.express='^5.0.0'
npm ci
```

Gerçek çıktı:

```
npm error code EUSAGE
npm error `npm ci` can only install packages when your package.json and
package-lock.json or npm-shrinkwrap.json are in sync.
npm error Invalid: lock file's express@4.19.2 does not satisfy express@5.2.1
```

`npm ci` **reddetti**. Bu istenen davranıştır: CI ortamı sessizce farklı bir
sürüm kurmaz.

Geri alın:

```bash
npm pkg set dependencies.express='4.19.2'
npm ci --no-audit --no-fund
cd ..
```

| | `npm ci` | `npm install` |
|---|---|---|
| Kaynak | Yalnızca lock | package.json + lock |
| Lock'u değiştirir mi | Hayır | Evet |
| Çelişkide | Hata verir | Lock'u günceller |
| `node_modules` | Siler, sıfırdan kurar | Günceller |
| Nerede | CI ve imaj build | Geliştirici makinesi |

#### 5. Geçirgen bağımlılıkları sayın (5 dk)

```bash
cd api
python3 -c "import json;print('dogrudan yazdiginiz:', len(json.load(open('package.json'))['dependencies']), 'paket')"
ls node_modules | grep -v '^\.' | wc -l | awk '{print "kurulan toplam    :", $1, "paket"}'
npm ls path-to-regexp
cd ..
```

Gerçek çıktı:

```
dogrudan yazdiginiz: 5 paket
kurulan toplam    : 300 paket
ctech-store-api@1.0.0
└─┬ express@4.19.2
  └── path-to-regexp@0.1.7
```

Beş bağımlılık yazdınız, üç yüz paket geldi. `path-to-regexp` sizin
seçiminiz değil; express getirdi.

Bu sayıyı aklınızda tutun. **Gün 3'te bu üç yüz paketi tarayacağız, Gün 9'da
içlerindeki açıkları kapatacağız.** `path-to-regexp` orada tekrar karşınıza çıkacak.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-01/dogrula.sh 3
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `git tag` "already exists" | Etiket zaten var | `git tag -d v1.0.0` sonra tekrar |
| `git push --tags` reddedildi | Etiket uzakta var | `git push --tags --force` yerine yeni sürüm numarası kullanın |
| Betik "Etiket bulunamadi" diyor | `v1.0.0` oluşturulmadı | Adım 1'i tekrarlayın |
| Önerilen sürüm beklediğiniz değil | Commit mesajı biçimi yanlış | `git log --oneline` ile mesajları kontrol edin; `feat:` ve `fix:` küçük harf |
| `npm pkg set` çalışmıyor | npm 7'den eski | `npm --version`; 10 olmalı |
| `npm ci` hata vermedi | Aralık lock ile hâlâ uyumlu | `^5.0.0` yazdığınızdan emin olun |
| `npm ls` "extraneous" diyor | node_modules bozuk | `rm -rf node_modules && npm ci` |

### Bitirdiyseniz

- `git tag -l --sort=-v:refname` ile etiketleri sürüm sırasına dizin.
  Alfabetik sıralamadan farkı ne? `v1.10.0` ile `v1.9.0` hangisi büyük?
- `.gitlab-ci.yml` henüz yok ama planlayın: bir etiket push edildiğinde
  çalışacak job'ın kuralı nasıl yazılır? (Gün 4'te uygulayacağız.)
- `npm pkg set dependencies.lodash='^4.17.20'` yapıp `npm install` çalıştırın.
  Lock'taki sürüm değişti mi? Neden?
- Uygulamada `lodash 4.17.20` sabit yazılı. Bu bilinçli. `npm ls lodash`
  çalıştırıp sürümü not edin; Gün 3'te bu paketin neden seçildiğini göreceksiniz.
