# Gün 1 · Modül 2 — Git ve branching stratejileri
## Lab: Feature branch, bilinçli conflict ve merge request akışı

**Süre:** 40 dk · **Ön koşul:** GitLab hesabı ve proje erişimi

> **Hangi adım neyi gerektirir:** Adım 1-2, 4-5, 8-9 saf yerel git'tir; hiçbir
> sunucu istemez. Adım 3 bir uzak depo, adım 6-7 merge request arayüzü,
> adım 10 protected branch ayarı ister. Eğitim GitLab'ı olmadan denemek
> isterseniz labın sonundaki **"Eğitim GitLab'ı olmadan"** bölümüne bakın.

### Modülden hatırlayın

- Merge, iki dalın geçmişini birleştirip yeni bir commit üretir. Rebase,
  commit'leri hedef dalın üstüne yeniden yazar.
- Conflict, iki dalın **aynı dosyanın aynı satırlarını** değiştirmesiyle oluşur.
  Git farklı satırları kendi birleştirir.
- Trunk-Based'de dallar kısa ömürlüdür; conflict az ve küçük olur.
  GitFlow'da dallar uzun yaşar; conflict büyür.
- Merge request, kod incelemesinin ve otomatik kontrollerin buluşma noktasıdır.

### Ne yapacaksınız

Örnek uygulamayı kendi GitLab deponuza alacak, iki dal açıp **garantili bir
conflict** üretecek, çözüp merge request ile birleştireceksiniz.

Bu depo eğitimin on günü boyunca kullanılacak. Bugün kurduğunuz yapıyı her gün
üstüne ekleyeceksiniz.

### Başlamadan önce

```bash
git --version
curl -fsS -o /dev/null -w "GitLab: HTTP %{http_code}\n" http://gitlab.egitim.local/-/readiness?all=1
ls ~/lab/uygulama
```

Beklenen çıktı:

```
git version 2.43.0
GitLab: HTTP 200
README.md  SURUM-NOTLARI.md  api  db  web
```

### Adımlar

#### 1. Depoyu hazırlayın

```bash
cp -r ~/lab/uygulama ~/ctech-store
cd ~/ctech-store
```

#### 2. Git deposunu başlatın

`<KATILIMCI>` yerine kendi kullanıcı adınızı yazın, örnek `katilimci01`.

```bash
git init -b main
git config user.name "<KATILIMCI>"
git config user.email "<KATILIMCI>@egitim.local"
git add -A
git commit -m "ilk hal: Ctech Store uygulamasi"
```

Ne olduğuna bakın:

```bash
git log --oneline
git cat-file -p HEAD
```

İkinci komut commit nesnesinin kendisini gösterir: `tree`, `author`, `committer`.
Modülde konuşulan nesne modeli budur.

#### 3. Uzak depoyu bağlayın ve itin

```bash
git remote add origin http://gitlab.egitim.local/egitim/<KATILIMCI>-ctech-store.git
git push -u origin main
```

Beklenen çıktı (son satırlar):

```
To http://gitlab.egitim.local/egitim/katilimci01-ctech-store.git
 * [new branch]      main -> main
branch 'main' set up to track 'origin/main'.
```

Şifreyi her seferinde yazmamak için:

```bash
git config --global credential.helper "cache --timeout=28800"
```

#### 4. Birinci dalı açın ve değiştirin

```bash
git checkout -b ozellik/kargo-notu
```

`SURUM-NOTLARI.md` dosyasını açın. `## Yayinlanmamis` bölümündeki
`- (buraya yazin)` satırını şu satırla değiştirin:

```
- Kargo ucreti esigi surum notlarina eklendi
```

```bash
git commit -am "docs: kargo ucreti esigi surum notuna eklendi"
git push -u origin ozellik/kargo-notu
```

#### 5. İkinci dalı `main` üzerinden açın

Önemli: ikinci dalı birinci daldan değil, `main`'den açın.

```bash
git checkout main
git checkout -b ozellik/metrik-notu
```

`SURUM-NOTLARI.md` dosyasında **aynı satırı** bu sefer şununla değiştirin:

```
- Metrik uc noktasina cache sayaci eklendi
```

```bash
git commit -am "docs: cache sayaci surum notuna eklendi"
git push -u origin ozellik/metrik-notu
```

İki dal aynı dosyanın aynı satırını değiştirdi. Conflict garantilidir.

#### 6. Birinci dalı merge request ile birleştirin

Tarayıcıda `http://gitlab.egitim.local/egitim/<KATILIMCI>-ctech-store` açın.

1. **Code > Merge requests > New merge request**
2. Kaynak dal `ozellik/kargo-notu`, hedef dal `main`
3. **Compare branches and continue**
4. Başlığı boşaltmayın, **Create merge request**
5. **Merge**

#### 7. İkinci merge request'i açın ve conflict'i görün

Aynı adımları `ozellik/metrik-notu` için tekrarlayın. GitLab şunu gösterir:

```
There are merge conflicts
```

`Merge` düğmesi devre dışıdır.

#### 8. Conflict'i yerelde çözün

```bash
git checkout main
git pull
git checkout ozellik/metrik-notu
git merge main
```

Gerçek çıktı:

```
Auto-merging SURUM-NOTLARI.md
CONFLICT (content): Merge conflict in SURUM-NOTLARI.md
Automatic merge failed; fix conflicts and then commit the result.
```

Durumu görün:

```bash
git status --short
```

```
UU SURUM-NOTLARI.md
```

`UU` = her iki tarafta da değişmiş, birleştirilmemiş. Dosyayı açın:

```
<<<<<<< HEAD
- Metrik uc noktasina cache sayaci eklendi
=======
- Kargo ucreti esigi surum notlarina eklendi
>>>>>>> main
```

| İşaret | Anlamı |
|---|---|
| `<<<<<<< HEAD` | Bulunduğunuz dalın hâli başlar |
| `=======` | Ayıraç |
| `>>>>>>> main` | Getirdiğiniz dalın hâli biter |

#### 9. Doğru çözümü seçin

Bu vakada **her iki satır da** kalmalıdır; biri diğerini geçersiz kılmıyor.
İşaret satırlarını silin ve iki maddeyi de bırakın:

```
- Metrik uc noktasina cache sayaci eklendi
- Kargo ucreti esigi surum notlarina eklendi
```

```bash
git add SURUM-NOTLARI.md
git commit -m "merge: main -> ozellik/metrik-notu, surum notlari birlestirildi"
git push
```

GitLab'daki merge request kendiliğinden güncellenir ve `Merge` düğmesi
tekrar aktif olur. Merge edin.

#### 10. `main` dalını korumaya alın

**Settings > Repository > Protected branches**:

- Branch: `main`
- Allowed to merge: `Maintainers`
- Allowed to push and merge: **No one**

Denemesini yapın:

```bash
git checkout main && git pull
echo "# deneme" >> SURUM-NOTLARI.md
git commit -am "dogrudan push denemesi"
git push
```

Beklenen çıktı:

```
remote: GitLab: You are not allowed to push code to protected branches on this project.
```

Geri alın:

```bash
git reset --hard origin/main
```


### `git pull` "Aborting" diyorsa

Bu, katılımcıların en sık takıldığı yerdir ve **üç ayrı arıza** aynı kelimeyi
kullanır. Önce hangisi olduğuna bakın; çözümleri farklıdır.

#### Vaka 1 — commit edilmemiş değişikliğiniz var

```
error: Your local changes to the following files would be overwritten by merge:
	SURUM-NOTLARI.md
Please commit your changes or stash them before you merge.
Aborting
```

**Sebep:** Uzakta değişen bir dosyayı siz de değiştirdiniz ama commit
etmediniz. Git, kaydedilmemiş emeğinizi üstüne yazmayı reddediyor. Bu bir
koruma, bir hata değil.

**Önce ne olduğunu görün:**

```bash
git status --short          # hangi dosyalar
git diff                    # ne degistirmissiniz
```

Üç çözüm var, hangisini istediğinize göre seçin:

| Ne istiyorsunuz | Komut |
|---|---|
| Değişikliğim kalsın, ayrı commit olsun | `git commit -am "wip: ..."` sonra `git pull` |
| Değişikliğim kalsın ama şimdi commit etmeyeyim | `git stash` → `git pull` → `git stash pop` |
| Değişikliğim gitsin, uzaktaki kazansın | `git checkout -- <dosya>` sonra `git pull` |

**Stash yolunda dikkat:** `git stash pop` aynı satırlara dokunuyorsa
conflict verir — ama bu iyi haberdir, iş kaybolmadı:

```
CONFLICT (content): Merge conflict in dosya.txt
The stash entry is kept in case you need it again.
```

Dosyada şunu görürsünüz:

```
<<<<<<< Updated upstream
BASKASI-DEGISTIRDI
=======
BIZ-DEGISTIRDIK
>>>>>>> Stashed changes
```

Adım 9'daki gibi çözün, sonra `git stash drop` ile stash'i temizleyin.
`pop` conflict verdiğinde stash **silinmez**; unutulursa ilerideki
`stash pop`'lar karışır.

#### Vaka 2 — iki taraf da commit etmiş (dallar ayrışmış)

```
hint:   git config pull.rebase false  # merge
hint:   git config pull.rebase true   # rebase
hint:   git config pull.ff only       # fast-forward only
fatal: Need to specify how to reconcile divergent branches.
```

**Sebep:** Siz de commit attınız, uzakta da commit var. Git ikisini nasıl
birleştireceğine **kendi başına karar vermek istemiyor** (Git 2.27'den beri).
Sizin söylemeniz gerekiyor.

İki gerçek seçenek var:

```bash
git pull --rebase       # commit'leriniz uzaktakilerin USTUNE tasinir
git pull --no-rebase    # merge commit olusur
```

Sonuç gerçekten farklıdır:

```
--rebase                          --no-rebase
* biz: satir2 degisti             *   merge: origin/main
* baskasi: ikinci degisiklik      |* baskasi: satir2 degisti         | * baskasi: ucuncu
* ilk                             * | biz: ikinci
                                  |/
```

| | `--rebase` | `--no-rebase` (merge) |
|---|---|---|
| Geçmiş | Doğrusal, okunması kolay | Dallanma görünür |
| Commit kimlikleri | **Değişir** (yeniden yazılır) | Korunur |
| Paylaşılmış dalda | **Tehlikeli** — başkası o commit'leri almışsa bozar | Güvenli |
| Kendi özellik dalınızda | Tercih edilir | Olur |

**Kural:** Kendi dalınızda `--rebase`, paylaşılan dalda `--no-rebase`.

##### Bu kural neden var

Tek bir sebebi var: **rebase commit'i kopyalayıp yenisini yazar, eskisini
atar.** Mesaj ve içerik aynı kalır, ama SHA değişir — yani Git için o
artık *başka bir commit*'tir.

Ali ile Veli aynı dalda çalışıyor. Ali iki commit atıp itti, Veli onları aldı:

```
Ali  : 83c5abe ali: ikinci   57db25d ali: birinci
Veli : 83c5abe ali: ikinci   57db25d ali: birinci     <- ayni SHA'lar
```

Ali dalı `main` üzerine rebase ediyor:

```bash
git rebase main
```

```
Ali  : c7f982a ali: ikinci   ac36892 ali: birinci   840c2a8 main: baska bir is
```

**Mesajlar aynı, SHA'lar farklı.** `57db25d` gitti, yerine `ac36892` geldi.

Ali push etmek istiyor:

```
 ! [rejected]  ortak-dal -> ortak-dal (non-fast-forward)
```

Reddedildi, çünkü uzaktaki geçmiş artık Ali'ninkiyle uyuşmuyor. Tek yolu
zorlamak:

```bash
git push --force
```

Bu komut uzaktaki `57db25d` ve `83c5abe`'yi **siler**. Ama Veli'nin
diskinde hâlâ duruyorlar. Veli hiçbir şey yapmadan `git pull` diyor:

```
*   d1d8b08 Merge branch 'ortak-dal' ...
|\
| * c7f982a ali: ikinci        <- Ali'nin yeni kopyalari
| * ac36892 ali: birinci
| * 840c2a8 main: baska bir is
* | 83c5abe ali: ikinci        <- Veli'deki eski kopyalar
* | 57db25d ali: birinci
|/
* 0c6a97e temel
```

```bash
git log --oneline | grep -c "ali: birinci"
2
```

**Aynı iş geçmişte iki kere.** Veli bunu push ederse Ali de aynı karmaşayı
alır. Üç kişilik bir ekipte bu birkaç saat sürer; on kişilik ekipte gün
kaybı olur.

##### Kendi dalınızda neden sorun değil

Aynı işlem, kimsenin almadığı bir dalda hiçbir şey bozmaz:

- Commit'leri yeniden yazarsınız → kimsede eski kopya yok
- `push --force` gerekir ama kimseyi etkilemez
- Karşılığında düz, okunabilir bir geçmiş kazanırsınız

Bu yüzden özellik dalınızı merge request açmadan önce
`git rebase main` ile temizlemek yaygın ve iyi bir alışkanlıktır.

##### Pratik ayrım

Tek soru yeterli: **"bu dalı benden başkası çekti mi?"**

| Durum | Ne yapın |
|---|---|
| Dal yalnızca bende, henüz push etmedim | `--rebase` serbest |
| Push ettim ama kimse çekmedi (merge request henüz açık değil) | `--rebase` + `--force-with-lease` |
| Başkası da bu dalda çalışıyor | **`--no-rebase`** |
| `main` ya da `develop` gibi ana dallar | **Asla rebase etmeyin** |

##### `--force` yerine `--force-with-lease`

Zorlamak zorunda kaldığınızda hangisini kullandığınız fark eder.

Senaryo: Ali bir commit'i yeniden yazdı. Bu arada Veli dala bir şey itti,
Ali'nin haberi yok.

```bash
git push --force-with-lease
```

```
 ! [rejected]  main -> main (stale info)
```

Reddetti. `stale info` = "uzaktaki durum senin bildiğinden farklı, önce bak."

Aynı yerde:

```bash
git push --force
```

```
(itildi)
```

Veli'nin commit'i **sessizce silindi**. Hiçbir uyarı yok.

`--force-with-lease`, en son `fetch` ettiğiniz uzak durumu hatırlar ve
yalnızca o hâlâ geçerliyse yazar. Alışkanlık olarak `--force` yerine bunu
kullanın; maliyeti sıfır, kazancı başkasının bir günlük işi.

Bir kez seçip kalıcı yapmak isterseniz:

```bash
git config --global pull.rebase true    # varsayilaniniz rebase olsun
```

Rebase sırasında conflict çıkarsa akış farklıdır — `git commit` **yoktur**:

```bash
# dosyayi duzeltin, sonra
git add <dosya>
git rebase --continue
# vazgecmek isterseniz
git rebase --abort
```

#### Vaka 3 — `pull.ff only` ayarlı

```
fatal: Not possible to fast-forward, aborting.
```

**Sebep:** Ayarınız "yalnızca fast-forward" diyor ama dallar ayrışmış;
fast-forward mümkün değil. Vaka 2'nin ayar yapılmış hâlidir.

**Çözüm:** O seferlik açıkça belirtin:

```bash
git pull --rebase        # ya da --no-rebase
```

Ayarı görmek için: `git config --get pull.ff`

#### Hangi vakada olduğunuzu bir komutla anlayın

```bash
git fetch && git status -sb
```

Üç olası çıktı:

```
## main...origin/main [behind 1]              <- sorunsuz, fast-forward olur

## main...origin/main [ahead 1, behind 1]     <- dallar ayrismis, Vaka 2 veya 3

## main...origin/main [behind 1]
 M SURUM-NOTLARI.md                           <- commit edilmemis degisiklik, Vaka 1
```

Okuma kuralı:

| Ne görüyorsunuz | Hangi vaka |
|---|---|
| Yalnızca `behind` ve alt satır yok | Sorun yok, `git pull` çalışır |
| `ahead` **ve** `behind` birlikte | Vaka 2 (ya da ayar varsa Vaka 3) |
| Altta ` M` / `UU` satırı | Vaka 1 — önce onu halledin |

`git fetch` önce çağrılıyor çünkü `status` yalnızca **son bilinen** uzak
durumu gösterir; fetch etmeden "behind" sayısı eski olabilir.

### Eğitim GitLab'ı olmadan

> **Kendi GitHub hesabınızı kullanıyorsanız** doğrudan
> [`GITHUB-ILE-CALISTIRMA.md`](GITHUB-ILE-CALISTIRMA.md) dosyasına geçin;
> bu labın tüm adımlarının GitHub karşılığı orada. Aşağıdaki iki seçenek
> GitHub kullanmayacaklar içindir.

Bu labı eğitimden önce denemek ya da GitLab ayakta değilken çalışmak
isterseniz iki seçenek var.

#### Seçenek A — yerel bare repo (hiç sunucu yok)

Uzak depo yerine diskte bir bare repo kullanın. Git'in tüm mekaniği aynen
çalışır; yalnızca merge request arayüzü ve protected branch olmaz.

```bash
git init --bare ~/uzak.git
cd ~/ctech-store
git remote add origin ~/uzak.git
git push -u origin main
```

Bundan sonra adım 4, 5, 8, 9 aynen uygulanır. Adım 6 ve 7'de merge
request yerine yerelde birleştirin:

```bash
# Adim 6 karsiligi
git checkout main
git merge --no-ff ozellik/kargo-notu -m "merge: ozellik/kargo-notu -> main"
git push origin main

# Adim 7-8: ikinci dalda conflict aynen olusur
git checkout ozellik/metrik-notu
git merge main
```

Adım 10 (protected branch) sunucu tarafı bir ayardır; yerel bare repo'da
karşılığı yoktur, atlayın.

Doğrulamayı uzak depo adresinizle çalıştırın:

```bash
GITLAB_HOST="uzak.git" ~/lab/lablar/gun-01/dogrula.sh 2
```

7 kontrolün tamamı geçer.

#### Seçenek B — kendi GitLab.com hesabınız

Merge request akışını ve protected branch'i de denemek istiyorsanız
GitLab.com'da ücretsiz bir proje açın:

```bash
git remote add origin https://gitlab.com/<kullanici-adiniz>/ctech-store.git
git push -u origin main
```

Labın tamamı, adım 10 dahil, hiçbir değişiklik olmadan çalışır.

```bash
GITLAB_HOST="gitlab.com" ~/lab/lablar/gun-01/dogrula.sh 2
```

> **Neden GitHub değil:** Eğitimin Gün 4, 5, 6 ve 9'u GitLab CI üzerine
> kurulu — 705 satır `.gitlab-ci.yml`, 15 farklı `CI_*` değişkeni, GitLab
> Container Registry, package registry ve deploy token. Müfredat da
> "merge request" terimini kullanıyor; GitHub'da karşılığı "pull request".
> Gün 1'i GitHub'da yapıp Gün 4'te GitLab'a dönmek, kurduğunuz depoyu
> taşımak demektir. Denemek istiyorsanız GitLab.com aynı işi görür ve
> hiçbir şey değişmez.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-01/dogrula.sh 2
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `push` sırasında 403 | Kullanıcı projeye üye değil | Eğitmene söyleyin, proje üyeliği eksik olabilir |
| Kimlik sürekli soruluyor | credential helper yok | `git config --global credential.helper "cache --timeout=28800"` |
| `remote origin already exists` | Adım 3 iki kez çalıştırıldı | `git remote set-url origin <adres>` |
| Conflict çıkmadı | İkinci dal `main` yerine birinci daldan açıldı | `git checkout main` yapıp 5. adımı tekrarlayın |
| `commit` "nothing to commit" diyor | `git add` unutuldu | `git add SURUM-NOTLARI.md` sonra commit |
| Dosyada hâlâ `<<<<<<<` var | İşaret satırları silinmedi | Üç işaret satırını da silin |
| `push` "rejected - fetch first" | Uzak dal ilerlemiş | `git pull --rebase` sonra tekrar push |
| `pull` "Aborting" diyor | Üç ayrı sebebi var | Yukarıdaki **"`git pull` \"Aborting\" diyorsa"** bölümü |
| `stash pop` conflict verdi | Aynı satırlar iki tarafta da değişmiş | Çözün, sonra `git stash drop` ile stash'i silin |
| Rebase ortasında kaldınız | `git commit` çalışmaz | `git add <dosya>` + `git rebase --continue`, ya da `git rebase --abort` |

### Bitirdiyseniz

- Aynı conflict'i `git rebase main` ile çözün. `git log --graph --oneline --all`
  çıktısındaki fark ne? Hangi durumda hangisini tercih edersiniz?
- `.gitlab/CODEOWNERS` dosyası oluşturup `api/` dizinine bir sahip atayın.
  Merge request açtığınızda ne değişti?
- `git cat-file -p HEAD^{tree}` çalıştırın. Commit'in içindeki ağaç yapısını
  görün. `blob` ve `tree` nesneleri neyi temsil ediyor?
