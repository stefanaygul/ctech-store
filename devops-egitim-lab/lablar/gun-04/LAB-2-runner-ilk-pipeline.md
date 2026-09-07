# Gün 4 · Modül 2 — Runner mimarisi ve pipeline-as-code
## Lab: Runner kurulumu ve ilk pipeline'ın çalıştırılması

**Süre:** 40 dk · **Ön koşul:** Lab 1

### Modülden hatırlayın

- Runner, job'ları çalıştıran ajandır. GitLab sunucusu yalnızca koordine eder.
- Executor tipleri: `shell` (host üzerinde, izolasyon yok),
  `docker` (her job temiz bir container'da), `kubernetes` (her job bir pod).
- Runner etiketleri (tags) job yönlendirmesini belirler.
  "Run untagged jobs" kapalıysa etiketsiz job'lar hiç çalışmaz.
- CI değişkenleri iki koruma seviyesine sahiptir: **masked** (log'da gizlenir),
  **protected** (yalnızca korumalı dal ve etiketlerde görünür).
- Pipeline kodu ortaklaştırılabilir: `include`, `extends`, `!reference`.

### Ne yapacaksınız

Kendi makinenizde bir runner kaydedip tek job'lık bir pipeline
çalıştıracaksınız. Amaç karmaşık bir pipeline yazmak değil; **işin runner'a
ulaştığını ve çalıştığını** görmek.

Bu çalışmazsa Lab 3'te yazacağınız her şey havada kalır.

### Başlamadan önce

```bash
gitlab-runner --version
docker info --format 'Docker: {{.ServerVersion}}'
curl -fsS -o /dev/null -w "GitLab: HTTP %{http_code}\n" http://gitlab.egitim.local/-/readiness?all=1
docker network inspect ctech-lab --format 'ag: {{.Name}}' 2>/dev/null || echo "ctech-lab agi yok"
```

### Adımlar

#### 1. Kayıt token'ini alın (5 dk)

Tarayıcıda projenizi açın:
`http://gitlab.egitim.local/egitim/<KATILIMCI>-ctech-store`

1. **Settings > CI/CD > Runners**
2. **Project runners** bölümünde **New project runner**
3. **Tags** alanına `docker` yazın
4. **Run untagged jobs** kutusunu **işaretleyin**
5. **Create runner**
6. Ekranda çıkan `glrt-` ile başlayan token'i kopyalayın

Token yalnızca bir kez gösterilir.

#### 2. Runner'ı kaydedin (10 dk)

`<TOKEN>` ve `<EGITMEN_IP>` değerlerini doldurun. Komutu **kopyalayın**,
elle yazmayın.

```bash
sudo gitlab-runner register \
  --non-interactive \
  --url "http://gitlab.egitim.local" \
  --token "<TOKEN>" \
  --executor "docker" \
  --docker-image "alpine:3.20" \
  --docker-network-mode "ctech-lab" \
  --docker-volumes "/var/run/docker.sock:/var/run/docker.sock" \
  --docker-extra-hosts "gitlab.egitim.local:<EGITMEN_IP>" \
  --docker-extra-hosts "registry.egitim.local:<EGITMEN_IP>" \
  --docker-extra-hosts "sonar.egitim.local:<EGITMEN_IP>" \
  --description "$(hostname)-runner"
```

Beklenen çıktı (son satır):

```
Runner registered successfully. Feel free to start it, but if it's running
already the config should be automatically reloaded!
```

Her parametrenin karşılığı:

| Parametre | Neden gerekli | Eksikse ne olur |
|---|---|---|
| `--executor docker` | Her job temiz container'da | Job'lar birbirini kirletir |
| `--docker-volumes /var/run/docker.sock` | Job içinden `docker build` | Lab 3'te build job'ı düşer |
| `--docker-network-mode ctech-lab` | Job'ın Gün 6 hedeflerine erişimi | **Sorun Gün 6'da ortaya çıkar** |
| `--docker-extra-hosts` | Job container'ı host'un `/etc/hosts` dosyasını görmez | Registry ve GitLab adı çözülmez |

> **Güvenlik notu.** Docker soketini job'a açmak, job'a makinenin tamamına
> erişim vermek demektir. Eğitim ortamında kabul edilebilir; üretimde
> Kaniko, Buildah ya da ayrı bir build servisi kullanılır. Lab 3'te bu
> üç yaklaşımı karşılaştıracağız.

Doğrulayın:

```bash
sudo gitlab-runner verify
sudo gitlab-runner list
```

Tarayıcıda **Settings > CI/CD > Runners** sayfasında runner'ınızın yanında
yeşil bir nokta görmelisiniz.

#### 3. İlk pipeline dosyasını yazın (8 dk)

Depo kökünde `.gitlab-ci.yml` oluşturun:

```yaml
stages:
  - dogrula

runner-calisiyor-mu:
  stage: dogrula
  image: alpine:3.20
  script:
    - echo "Runner ayakta."
    - 'echo "Proje      : $CI_PROJECT_PATH"'
    - 'echo "Dal        : $CI_COMMIT_REF_NAME"'
    - 'echo "Commit     : $CI_COMMIT_SHORT_SHA"'
    - 'echo "Runner     : $CI_RUNNER_DESCRIPTION"'
    - echo "Calisma dizini icerigi:"
    - ls -la
```

> **Dikkat.** `echo "Proje      : $CI_PROJECT_PATH"` satırları tek tırnak
> içinde. YAML'de tırnaksız bir satırda iki nokta ve boşluk yan yana gelirse
> satır bir eşleme olarak ayrıştırılır ve pipeline hata verir. Sahada çok
> sık yapılan bir hatadır.

```bash
git add .gitlab-ci.yml
git commit -m "ci: ilk pipeline"
git push
```

#### 4. Pipeline'ı izleyin (5 dk)

Tarayıcıda **Build > Pipelines**. Job'a tıklayıp log'u okuyun.

Görmeniz gerekenler:

```
Running with gitlab-runner 17.x.x
  on katilimci01-runner ...
Preparing the "docker" executor
Using Docker executor with image alpine:3.20 ...
Getting source from Git repository
$ echo "Runner ayakta."
Runner ayakta.
$ echo "Proje      : $CI_PROJECT_PATH"
Proje      : egitim/katilimci01-ctech-store
Job succeeded
```

Log'un ilk üç satırı size runner mimarisini gösterir: hangi runner aldı,
hangi executor kullandı, hangi imajda çalıştı.

#### 5. Değişken korumasını deneyin (7 dk)

**Settings > CI/CD > Variables > Add variable**:

| Alan | Değer |
|---|---|
| Key | `ORTAM_ADI` |
| Value | `egitim` |
| Protect variable | işaretlemeyin |
| Mask variable | işaretlemeyin |

İkinci bir değişken daha ekleyin, bu sefer **maskeli**:

| Alan | Değer |
|---|---|
| Key | `SAHTE_PAROLA` |
| Value | `cok-gizli-deger-12345` |
| Mask variable | **işaretleyin** |

Script listesine ekleyin:

```yaml
    - 'echo "Ortam      : $ORTAM_ADI"'
    - 'echo "Parola     : $SAHTE_PAROLA"'
```

İtin ve log'a bakın. `ORTAM_ADI` görünür, `SAHTE_PAROLA` yerine `[MASKED]`
yazar. Maskeleme yalnızca log çıktısını gizler; değişken job içinde
kullanılabilir durumdadır.

Şimdi `SAHTE_PAROLA` değişkenini **Protect variable** yapın ve bir özellik
dalından pipeline çalıştırın. Değer boş gelir; korumalı değişkenler yalnızca
korumalı dallarda görünür.

Test bitince `SAHTE_PAROLA` değişkenini silin.

#### 6. Doğrulama için GitLab token'i hazırlayın (5 dk)

Sonraki günlerin `dogrula.sh` betikleri pipeline durumunu GitLab'a sorar.

1. Sağ üst köşe > **Edit profile > Access tokens**
2. **Add new token**: ad `lab-dogrulama`, kapsam **api**
3. Kaydedin:

```bash
printf '%s' '<TOKEN>' > ~/.ctech-gitlab-token
chmod 600 ~/.ctech-gitlab-token
echo "PROJE=egitim/<KATILIMCI>-ctech-store" > ~/.ctech-lab-env
```

Test edin:

```bash
curl -fsS -H "PRIVATE-TOKEN: $(cat ~/.ctech-gitlab-token)" \
  "http://gitlab.egitim.local/api/v4/projects/egitim%2F<KATILIMCI>-ctech-store" \
  | python3 -c "import sys,json; print('proje:', json.load(sys.stdin)['path_with_namespace'])"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-04/dogrula.sh 2
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Pipeline "pending" bekliyor | Runner'da "Run untagged jobs" işaretsiz | GitLab'da runner ayarından işaretleyin |
| `register` "couldn't execute POST ... 404" | URL sonunda `/` var | `--url http://gitlab.egitim.local` |
| Job "Cannot connect to the Docker daemon" | Soket bağlanmamış | Runner'ı silip `--docker-volumes` ile yeniden kaydedin |
| Job "dial tcp: lookup gitlab.egitim.local" | `--docker-extra-hosts` eksik | Yeniden kaydedin |
| YAML hatası: "jobs config should contain..." | Girinti hatası | **Build > Pipeline editor > Validate** |
| `$ORTAM_ADI` boş geliyor | Değişken protected, dal korumalı değil | Protect kutusunu kaldırın |
| Runner yeşil ama iş almıyor | Servis durmuş | `sudo gitlab-runner status`, gerekirse `start` |

Runner'ı silip yeniden kaydetmek:

```bash
sudo gitlab-runner unregister --all-runners
# sonra adim 2'deki komutu tekrar calistirin
```

### Bitirdiyseniz

- İkinci bir job ekleyin ve aynı stage'de **paralel** çalıştıklarını görün.
- `rules: - if: '$CI_COMMIT_BRANCH == "main"'` ile yalnızca `main` dalında
  çalışan bir job yazın. Özellik dalına push edip atlandığını doğrulayın.
- `extends` ile iki job'ın ortak kısmını bir şablona çıkarın:
  ```yaml
  .ortak:
    image: alpine:3.20
    before_script: [echo "hazirlik"]
  job-a:
    extends: .ortak
  ```
- **Build > Pipeline editor > Visualize** sekmesinde pipeline grafiğini inceleyin.
