# Gün 1'i kendi GitHub hesabınızla çalıştırma

Eğitim paketi self-hosted GitLab'a göre yazıldı. Bu dosya, Gün 1'in dört
labını **kendi GitHub hesabınızla** çalıştırmak için gereken farkları
tek yerde toplar. Lab metinlerini açın, yalnızca burada belirtilen
adımlarda bu dosyaya bakın.

## Önce: hangi hesap

Makinenizde iki GitHub hesabı yetkili:

```bash
gh auth status
```

```
✓ Logged in to github.com account stefan-pensa   (aktif)
✓ Logged in to github.com account stefanaygul
```

SSH şu an `stefan-pensa` olarak bağlanıyor. `stefanaygul` kullanacaksanız
önce geçiş yapın ve doğrulayın:

```bash
gh auth switch --user stefanaygul
ssh -T git@github.com          # "Hi stefanaygul!" demeli
```

`Hi stefan-pensa!` diyorsa SSH anahtarı hâlâ diğer hesaba bağlıdır. İki yol:

```bash
# A) HTTPS + gh kimlik yardimcisi (en kolay)
gh auth setup-git
# remote'u https ile ekleyin (asagida)

# B) Hesaba ozel SSH anahtari
ssh-keygen -t ed25519 -f ~/.ssh/gh_stefanaygul -C stefanaygul -N ''
gh auth switch --user stefanaygul
gh ssh-key add ~/.ssh/gh_stefanaygul.pub --title "ctech-lab"
cat >> ~/.ssh/config <<'EOF'

Host github-stefanaygul
  HostName github.com
  User git
  IdentityFile ~/.ssh/gh_stefanaygul
  IdentitiesOnly yes
EOF
ssh -T git@github-stefanaygul   # "Hi stefanaygul!" demeli
```

B seçeneğinde remote adresi `git@github-stefanaygul:...` olur.

## Depoyu oluşturun

```bash
gh repo create ctech-store --private -d "DevOps egitimi Gun 1"
```

**Bu komut yalnızca GitHub tarafında boş bir depo açar.** Yerelde hiçbir şey
yapmaz: `git init` yapmaz, dizin oluşturmaz, remote eklemez. `--source`,
`--clone` ya da `--push` bayraklarından biri verilmediği sürece yerel
tarafa dokunmaz.

Dolayısıyla sıra şöyle olur:

| # | Ne | Nerede | Lab adımı |
|---|---|---|---|
| 1 | `gh repo create` | GitHub | (bu dosya) |
| 2 | `cp -r ~/lab/uygulama ~/ctech-store` | Yerel | LAB-2 adım 1 |
| 3 | `git init -b main` + ilk commit | Yerel | LAB-2 adım 2 |
| 4 | `git remote add origin ...` + `git push -u` | İkisi | LAB-2 adım 3 |

Yani **`git init` hâlâ gerekli** ve lab metnindeki 2. adım aynen uygulanır.

### Neden `gh repo create --source=. --push` değil

`gh repo create` bu bayraklarla 3. ve 4. adımı tek komuta indirir:

```bash
# ONERILMEZ (bu lab icin)
cd ~/ctech-store && git init -b main && git add -A && git commit -m "ilk hal"
gh repo create ctech-store --private --source=. --push
```

Çalışır, ama `git remote add` adımını gizler. Lab 2 adım 3'ün amacı
"uzak depo yereldeki bir isimden ibarettir" fikrini göstermek; komut
gizlenirse o ders kaçar. Kendi denemenizde kısayolu kullanabilirsiniz,
eğitimde uzun yolu kullandırın.

`--clone` de bir seçenek ama ters yönde çalışır: önce boş depoyu klonlar,
sonra dosyaları içine kopyalamanız gerekir. Bu labın akışına uymaz.

## Terim karşılıkları

| GitLab (lab metninde) | GitHub (sizde) |
|---|---|
| Merge request (MR) | Pull request (PR) |
| Settings > Repository > Protected branches | Settings > Rules > Rulesets (ya da Branches > Add rule) |
| `Allowed to push and merge: No one` | Ruleset'te `Restrict updates` + `Require a pull request` |
| Container Registry (`registry.egitim.local:5050`) | GHCR (`ghcr.io`) |
| Project Access Token | Personal Access Token (classic) ya da fine-grained |

---

## Modül 1 — Değer akışı

**Değişiklik yok.** Kâğıt üstünde atölye, hiçbir sunucuya dokunmaz.

---

## Modül 2 — Branch, conflict, merge request

`LAB-2-branch-conflict-mr.md` dosyasını açın. Şu adımlarda fark var:

### Adım 2 — git config

Lab `<KATILIMCI>@egitim.local` diyor. Kendi bilgilerinizi kullanın:

```bash
git config user.name "stefanaygul"
git config user.email "<github-hesabinizin-eposta-adresi>"
```

> E-posta GitHub'da kayıtlı olmalı, yoksa commit'ler profilinize bağlanmaz.
> Gizlilik için `<id>+stefanaygul@users.noreply.github.com` biçimini
> kullanabilirsiniz; GitHub Settings > Emails altında yazıyor.

### Adım 3 — uzak depoyu bağlayın

Lab'daki GitLab adresi yerine:

```bash
git remote add origin git@github.com:stefanaygul/ctech-store.git
git push -u origin main
```

SSH anahtarı ayrı hesaba bağlıysa (yukarıdaki B seçeneği):

```bash
git remote add origin git@github-stefanaygul:stefanaygul/ctech-store.git
```

Adımdaki `credential.helper` satırını atlayın; SSH kullanıyorsanız gerekmez.

### Adım 4, 5 — iki dal ve conflict

**Değişiklik yok.** Saf yerel git; lab'daki komutlar aynen çalışır.

### Adım 6 — birinci dalı PR ile birleştirin

Tarayıcı yerine komut satırından da yapabilirsiniz:

```bash
gh pr create --base main --head ozellik/kargo-notu \
  --title "docs: kargo ucreti esigi surum notuna eklendi" \
  --body "Surum notlarina kargo ucreti esigi eklendi."
gh pr merge ozellik/kargo-notu --merge
```

Tarayıcıda yapmak isterseniz: **Pull requests > New pull request**,
base `main`, compare `ozellik/kargo-notu`, **Create pull request**, **Merge**.

> `--merge` bilerek seçildi; `--squash` ya da `--rebase` kullanırsanız
> `main` dalında merge commit oluşmaz ve doğrulama betiğinin
> "main dalinda merge commit var" kontrolü kalır.

### Adım 7 — ikinci PR ve conflict

```bash
gh pr create --base main --head ozellik/metrik-notu \
  --title "docs: cache sayaci surum notuna eklendi" \
  --body "Surum notlarina cache sayaci eklendi."
gh pr view ozellik/metrik-notu --json mergeable,mergeStateStatus
```

Beklenen:

```json
{"mergeable":"CONFLICTING","mergeStateStatus":"DIRTY"}
```

GitLab'ın "There are merge conflicts" mesajının GitHub'daki karşılığı budur.

### Adım 8, 9 — conflict'i yerelde çözün

**Değişiklik yok.** Lab'daki komutlar ve `<<<<<<< HEAD` işaretleri aynen.

Çözdükten sonra:

```bash
git push
gh pr merge ozellik/metrik-notu --merge
```

### Adım 10 — main dalını korumaya alın

GitLab'ın protected branch'inin GitHub karşılığı ruleset'tir:

**Tarayıcıdan (önerilen):** **Settings > Rules > Rulesets > New branch ruleset**

- Name: `main korumasi`
- Enforcement status: `Active`
- Target branches: **Add target > Include default branch**
- Rules: `Require a pull request before merging` ve `Block force pushes`

**Komut satırından** isterseniz — iç içe yapı yüzünden `-f`/`-F` yerine
JSON gövde kullanın:

```bash
cat > /tmp/ruleset.json <<'EOF'
{
  "name": "main korumasi",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "pull_request" },
    { "type": "non_fast_forward" }
  ]
}
EOF
gh api -X POST repos/stefanaygul/ctech-store/rulesets --input /tmp/ruleset.json
```

> Bu komutu sizin hesabınızda çalıştırıp doğrulayamadım (yazma işlemi).
> Hata alırsanız tarayıcı yolunu kullanın; sonuç aynıdır.

Denemesini yapın:

```bash
git checkout main && git pull
echo "# deneme" >> SURUM-NOTLARI.md
git commit -am "dogrudan push denemesi"
git push
```

Beklenen:

```
remote: error: GH013: Repository rule violations found for refs/heads/main.
remote: - Changes must be made through a pull request.
```

> **Plan kısıtı olabilir.** GitHub'ın plan bazlı kuralları değişiyor;
> private depoda ruleset oluşturamıyorsanız iki seçeneğiniz var:
> depoyu geçici olarak public yapın, ya da bu adımı atlayın (doğrulama
> betiği protected branch kontrolü yapmıyor).
> ```bash
> gh repo edit stefanaygul/ctech-store --visibility public --accept-visibility-change-consequences
> ```
> Denedikten sonra geri private yapabilirsiniz.

Geri alın:

```bash
git reset --hard origin/main
```

### Doğrulama

```bash
GITLAB_HOST="github.com" ~/lab/lablar/gun-01/dogrula.sh 2
```

7 kontrolün tamamı geçer.

---

## Modül 3 — Sürüm yönetimi

`LAB-3-versiyonlama.md` **tamamen olduğu gibi çalışır.** Etiketleme,
Conventional Commits, `surum-onerisi.sh` ve lock dosyası deneyi
sunucudan bağımsız; `git push --tags` de GitHub'a gider.

```bash
~/lab/lablar/gun-01/dogrula.sh 3
```

9 kontrolün tamamı geçer.

Ek olarak GitHub'da etiketten yayın (release) oluşturabilirsiniz —
lab'da yok ama SemVer'in karşılığını görmek için faydalı:

```bash
gh release create v2.0.0 --title "v2.0.0" \
  --notes "$(./araclar/surum-onerisi.sh --changelog | sed -n '/changelog taslagi/,$p' | tail -n +2)"
```

---

## Modül 4 — Geliştirme ortamı

`LAB-4-gelistirme-ortami.md` dosyasının registry adımları GHCR'ye çevrilir.

### Adım — insecure registry kontrolü

**Atlayın.** GHCR TLS kullanır; `insecure-registries` gerekmez.

### Adım — registry'ye login

```bash
gh auth token | docker login ghcr.io -u stefanaygul --password-stdin
```

`Login Succeeded` görmelisiniz. Token'ın `write:packages` kapsamı yoksa:

```bash
gh auth refresh -h github.com -s write:packages,read:packages
```

### Adım — imaj push/pull denemesi

Lab'daki adresleri şununla değiştirin:

```bash
docker pull alpine:3.20
docker tag alpine:3.20 ghcr.io/stefanaygul/ctech-store/deneme:ilk
docker push ghcr.io/stefanaygul/ctech-store/deneme:ilk

docker rmi ghcr.io/stefanaygul/ctech-store/deneme:ilk
docker pull ghcr.io/stefanaygul/ctech-store/deneme:ilk
```

> GHCR'de paketler varsayılan olarak **private**'tır ve ilk push'ta
> depoya otomatik bağlanmaz. Görmek için:
> `gh api user/packages?package_type=container`

### Doğrulama

```bash
REGISTRY_HOST="ghcr.io" ~/lab/lablar/gun-01/dogrula.sh 4
```

---

## Gün 1'in tamamı

```bash
GITLAB_HOST="github.com" REGISTRY_HOST="ghcr.io" ~/lab/lablar/gun-01/dogrula.sh
```

## Buradan sonrası

**Gün 2 ve 3** de büyük ölçüde GitHub'la çalışır: Docker, Compose ve imaj
tarama yereldir, yalnızca registry adresleri GHCR olur.

**Gün 4'ten itibaren durum değişir.** Pipeline'lar GitLab CI ile yazılmış:
705 satır `.gitlab-ci.yml`, 15 farklı `CI_*` değişkeni, GitLab package
registry, deploy token ve SonarQube entegrasyonu. GitHub Actions'a
çevrilmeleri ayrı bir iş. Bunu birlikte değerlendireceğiz.
