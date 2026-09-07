# Gün 1 — DevOps Temelleri, Git ve Versioning

**Müfredat amacı:** Ortak kavram dilini kurmak, ekibin mevcut süreç
darboğazlarını görünür kılmak ve branching stratejisini netleştirmek.

**Gün sonu çıktısı:** Katılımcı kendi branch'ini push edebiliyor ve
çalışan bir Docker ortamına sahip.

| Modül | Lab | Süre |
|---|---|---|
| 1 · DevOps nedir, ne değildir | [Değer akışı haritalama atölyesi](LAB-1-deger-akisi.md) | 40 dk |
| 2 · Git ve branching stratejileri | [Branch, conflict ve merge request](LAB-2-branch-conflict-mr.md) | 40 dk |
| 3 · Versioning ve dependency management | [SemVer, Conventional Commits ve lock dosyası](LAB-3-versiyonlama.md) | 35 dk |
| 4 · Geliştirme ortamının hazırlanması | [Ortamın uçtan uca doğrulanması](LAB-4-gelistirme-ortami.md) | 30 dk |

Toplam lab süresi: 145 dk. Kalan süre anlatım, ara ve tartışma içindir.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:45 | Modül 1 anlatım |
| 09:45 - 10:25 | Lab 1 |
| 10:25 - 10:40 | Ara |
| 10:40 - 11:25 | Modül 2 anlatım |
| 11:25 - 12:05 | Lab 2 |
| 12:05 - 13:00 | Öğle |
| 13:00 - 13:45 | Modül 3 anlatım |
| 13:45 - 14:20 | Lab 3 |
| 14:20 - 14:35 | Ara |
| 14:35 - 15:20 | Modül 4 anlatım |
| 15:20 - 15:50 | Lab 4 |
| 15:50 - 16:00 | Gün kapanışı, `dogrula.sh` |

## GitLab bağımlılığı

Bugünün dört labından yalnızca ikisi sunucuya dokunur, o da kısmen:

| Modül | Sunucu gerekiyor mu | Ne için |
|---|---|---|
| 1 · Değer akışı | Hayır | Kâğıt üstünde atölye |
| 2 · Git ve branching | Kısmen | Merge request (adım 6-7), protected branch (adım 10) |
| 3 · Sürüm yönetimi | Hayır | Yalnızca `git push` satırları uzak depo ister |
| 4 · Geliştirme ortamı | Kısmen | Registry'ye `docker login` |

Modül 2'nin öğrettiği asıl şey — conflict üretimi ve çözümü — saf yerel
git'tir. Modül 3 baştan sona yereldir.

**Kendi GitHub hesabınızla çalıştırmak için:**
[`GITHUB-ILE-CALISTIRMA.md`](GITHUB-ILE-CALISTIRMA.md) — dört modülün
tamamının GitHub karşılığı (PR akışı, ruleset, GHCR) tek dosyada.

Eğitim GitLab'ı hazır değilse (deneme çalışması, kurulum gecikmesi) Modül 2
ve 3 yerel bir bare repo ile de çalıştırılabilir. Lab 2'nin sonundaki
**"Eğitim GitLab'ı olmadan"** bölümüne bakın. Doğrulama betiği
`GITLAB_HOST` ve `REGISTRY_HOST` değişkenleriyle uyum sağlar:

```bash
# kendi GitHub hesabiniz
GITLAB_HOST="github.com" REGISTRY_HOST="ghcr.io" ~/lab/lablar/gun-01/dogrula.sh

# yerel bare repo (hic sunucu yok)
GITLAB_HOST="uzak.git" ~/lab/lablar/gun-01/dogrula.sh 2
```

Modül 4'ün registry adımı gerçek bir registry ister; geçici olarak
`docker run -d -p 5000:5000 --name gecici-registry registry:2` yeterlidir.

**Not:** Bu yalnızca deneme ve kurtarma içindir. Gün 4'ten itibaren eğitim
GitLab'ı zorunludur: pipeline, runner, container registry, package registry
ve deploy token'lar oradan gelir.

## Gün sonunda

```bash
~/lab/lablar/gun-01/dogrula.sh
```

Tüm kontroller geçmeden günü kapatmayın. Geçmeyen kontroller ertesi sabahın
müdahale listesidir.
