# Sik takilinan noktalar

Her modül için beklenen hatalar, belirtileri ve hızlı çözümleri.
Lab metinlerindeki "Takılırsanız" tabloları katılımcı içindir;
bu belge **eğitmen içindir** ve kök nedenleri de içerir.

Bu belgeyi egitim sirasinda acik tutun.

---

## Gun 1

### Modül 1 — Değer akışı haritası

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Harita 4-5 adimda bitiyor | Katilimcilar surec adimlarini birlestiriyor | "Bu adim bitince is nerede bekliyor?" diye israrla sorun |
| Grup cozum onerilerine kayiyor | Haritalama bitmeden tartisma baslamis | Onerileri ayri bir "park listesi" kagidina yazdirin |
| Sureler tartismali | Farkli is turleri karistiriliyor | Tek bir gercek ornek sectirin: "gecen ay yaptigimiz su degisiklik" |
| "Bizim surecimiz iyi" | Bekleme sureleri hesaba katilmiyor | Takvim gunu olarak toplam sureyi hesaplattirin |

Bu labda teknik mudahale yoktur; egitmenin isi soru sormaktir.

### Modül 2 — Dal, çakışma, merge request

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `push` 403 doner | Kullanici projeye uye degil | GitLab'da **Project > Members**; `kurulum-ortak.sh` uye ekler, kontrol edin |
| Kimlik bilgisi surekli soruluyor | credential helper yok | `git config --global credential.helper "cache --timeout=28800"` |
| Conflict cikmiyor | Ikinci dal birinci daldan acilmis | `git checkout main` sonra dali yeniden acin |
| `<<<<<<<` satirlari commit edilmis | Isaretler silinmemis | `git show main:SURUM-NOTLARI.md | grep '<<<'` ile gosterin |
| Sadece bir not kalmis | Katilimci bir tarafi silmis | Bu vakada ikisi de kalmali; "hangi degisiklik gereksiz?" diye sorun |

> **Gün boyu tekrar eden soru: `git pull` "Aborting" diyor.**
> Üç ayrı arıza aynı kelimeyi kullanır; katılımcıyı komuta değil **teşhise**
> yönlendirin. Tek soru yeter: *"`git fetch && git status -sb` ne diyor?"*
>
> | Çıktı | Vaka | Çözüm |
> |---|---|---|
> | Altta ` M` / `UU` satırı | Commit edilmemiş değişiklik | `git stash` → `pull` → `stash pop` |
> | `ahead` **ve** `behind` birlikte | Dallar ayrışmış | `git pull --rebase` (kendi dalı) |
> | `fatal: Not possible to fast-forward` | `pull.ff only` ayarlı | O seferlik `--rebase` verin |
>
> Ayrıntı ve gerçek çıktılar: `lablar/gun-01/LAB-2-branch-conflict-mr.md`
> içindeki **"`git pull` \"Aborting\" diyorsa"** bölümü.
>
> **"Neden kendi dalımda rebase, paylaşılan dalda merge?"** sorusu mutlaka
> gelir. Cevabı anlatmayın, **gösterin**: rebase commit'i kopyalayıp
> yenisini yazar, SHA değişir. Karşı taraf eski SHA'yı elinde tuttuğu için
> `pull` ettiğinde aynı iş geçmişte iki kere görünür. Lab metnindeki
> **"Bu kural neden var"** bölümünde gerçek çıktılarıyla duruyor;
> tahtada `git log --oneline | grep -c "ali: birinci"` → `2` satırını
> göstermek genelde yetiyor.
>
> **Sık yapılan hata:** `stash pop` conflict verdiğinde stash silinmez.
> Katılımcı çözüp devam eder, `git stash drop` yapmaz, ertesi gün başka bir
> `pop` eski stash'i geri getirir ve kimse anlamaz.

### Modül 3 — Sürüm yönetimi

| Belirti | Kök neden | Müdahale |
|---|---|---|
| `surum-onerisi.sh` hiçbir şey önermiyor | Conventional Commits biçiminde commit yok | `git log --oneline` gösterin; `feat:`/`fix:` öneki şart |
| Etiket push edilmemiş | `git push --tags` ayrı bir komuttur | `git ls-remote --tags origin` ile kanıtlatın |
| `package.json` sürümü etiketle uyuşmuyor | `npm version` yerine elle etiketlenmiş | `npm version minor` etiketi de atar; ikisini ayrı yapmayın |
| BREAKING CHANGE major artırmıyor | Marker commit gövdesinde değil başlıkta | Gövdede `BREAKING CHANGE:` satırı olmalı |

### Modül 4 — Geliştirme ortamı

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `docker login` "http: server gave HTTP response to HTTPS client" | `insecure-registries` yok | `docker info | grep -A2 Insecure`; yoksa `kurulum-katilimci.sh` tekrar |
| `docker push` "denied" | Yanlis proje yolu | Yol `egitim/<katilimci>-ctech-store/...` olmali |
| `npm ci` EBADENGINE | Node 20 degil | `node --version`; makine hazirligi eksik |
| SSH "Permission denied" | Anahtar izinleri | `chmod 600 ~/.ssh/ctech_lab` |
| `ctech-app1` yok | Kurulum betigi yarim kalmis | `sudo ~/lab/ortam/kurulum-katilimci.sh ...` tekrar (idempotent) |

---

## Gun 2

### Modül 2 — Docker CLI ve veri kalıcılığı

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `pg_isready` uzun sure yanit vermiyor | Ilk acilista sema kuruluyor | 20 sn bekletin; gecmezse `docker logs demo-db` |
| "password authentication failed" | Eski volume farkli sifreyle olusmus | `docker volume rm demo-veri` |
| Bind mount'ta permission denied | Host dizin sahibi farkli | `sudo chown -R 999:999 /tmp/pg-bind` |

### Modül 3 — Dockerfile yazımı

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `COPY failed: file not found` | Build baglami yanlis | Komut `docker build ... api`; yollar `api/` icine gore |
| `npm ci` "can only install with an existing package-lock.json" | Lock dosyasi kopyalanmadi | Iki dosyayi da kopyalatin |
| Container hemen kapaniyor | `CMD` yanlis dosya | `docker logs`; dogru yol `src/index.js` |
| Build cok yavas (5+ dk) | `.dockerignore` yok, node_modules baglama gidiyor | Normaldir; Modul 4'te cozulecek |

**Ozel not:** Bu lab imaj cekmesi gerektigi icin ilk katilimcida 5-6 dakika
surebilir. On cekme yapildiysa 1 dakikadir.

### Modül 4 — Best practice

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `useradd: not found` | Alpine denenmis | Bu labda bullseye kullaniliyor; alpine Gun 3 Modul 1'de |
| `permission denied` calisma aninda | `USER` satiri `chown`'dan once | Siralamayi duzeltin |
| "Boyut dusmedi" sikayeti | Beklenen davranis | Bu labin dersi budur; olcum tablosunu gosterin |

---

## Gun 3

### Modül 1 — Multi-stage build

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `groupadd: not found` | Alpine'da yok | `addgroup -S app && adduser -S -G app app` |
| `COPY --from=deps` bulunamiyor | Asama adi yanlis | Birinci `FROM` satirinda `AS deps` |
| Boyut hala 1 GB+ | Ikinci `FROM` hala bullseye | Iki `FROM` satirini da kontrol ettirin |
| Status `unhealthy` | HEALTHCHECK komutu hatali | `docker inspect --format '{{json .State.Health}}'` |

### Modül 2 — Docker Compose

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `port is already allocated` | Onceki modullerden kalan container | `docker rm -f ctech-api` |
| api "database DOWN" | `DB_HOST=localhost` yazilmis | Servis adi olmali: `postgres` |
| Tablo yok, urun listesi bos | Volume zaten doluydu, init calismadi | `docker compose down -v` sonra `up` |
| `depends_on condition` hatasi | compose v1 kullaniliyor | `docker compose version` v2 olmali |

**En sik hata bu labda `DB_HOST` degeridir.** Compose'da servis adi
DNS adidir; `localhost` container'in kendisidir.

### Modül 3 — Registry ve etiketleme stratejisi

| Belirti | Kök neden | Müdahale |
|---|---|---|
| Digest boş dönüyor | `Accept` başlığında OCI medya tipleri yok | Manifest sorgusuna `application/vnd.oci.image.index.v1+json` ekletin |
| "İki etiket aynı digest'i gösteriyor, bu normal mi" | Etiket bir işaretçidir, kopya değildir | Retention'ın **manifesti** sildiğini, tüm etiketlerin birden gittiğini gösterin |
| Katılımcı yalnızca `latest` kullanıyor | Değişebilir etiketin riski anlaşılmamış | "Dün deploy ettiğin `latest` bugün hangi commit?" diye sorun |

### Modül 4 — İmaj güvenliği

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Trivy DB indirme cok uzun | Ilk indirme | Kurulumda yapilmis olmali; `--skip-db-update` |
| `ctech-api:v2` yok | Imaj silinmis | Referans sayilari kullanmasini soyleyin |
| `apk upgrade` sonrasi sayi degismedi | Build onbellekten geldi | `docker build --no-cache` |
| Sayilar dokumandan cok farkli | CVE veri tabani guncel | Normaldir; oran onemli |

---

## Gun 4

### Modül 1 — Elle ölçüm ve pipeline planı

| Belirti | Kök neden | Müdahale |
|---|---|---|
| Katılımcı doğrudan YAML yazmaya başlıyor | Planlama adımı atlanmış | Önce `PIPELINE-PLANI.md` istensin; YAML sonra |
| Elle süre ölçümü "yaklaşık" giriliyor | Gerçekten çalıştırılmamış | `time` ile ölçtürün; tahmin kabul etmeyin |
| Aşama sırası fail-fast değil | Maliyet düşünülmemiş | "En ucuz ve en kesin olan hangisi?" sorusunu sordurun |

### Modül 2 — Runner kaydı ve ilk pipeline

**Bu gunun en riskli labi budur. Sinifin ucte biri burada takilir.**

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Pipeline "pending" bekliyor | Runner "run untagged jobs" isaretsiz | GitLab'da runner ayarindan isaretleyin |
| `register` 404 | URL sonunda `/` var | `--url http://gitlab.egitim.local` |
| Job "Cannot connect to the Docker daemon" | Soket baglanmamis | Runner'i silip `--docker-volumes` ile yeniden kaydedin |
| Job "lookup gitlab.egitim.local" | `--docker-extra-hosts` eksik | Yeniden kaydedin; job container'i host'un hosts dosyasini gormez |
| Runner yesil ama is almiyor | Servis durmus | `sudo gitlab-runner status` / `start` |
| YAML "jobs config should contain..." | Girinti hatasi | **Pipeline editor > Validate** |

**Hazirlik:** Kayit komutunu tam haliyle bir dosyaya yazip
katilimcilara dagitin; elle yazmak hata uretir.

Runner silip yeniden kaydetme:

```bash
sudo gitlab-runner unregister --all-runners
sudo gitlab-runner register --non-interactive --url ... --token ... [digerleri]
```

### Modül 3 — Tam pipeline

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `docker: not found` | Job image'i yanlis | build job'lari `docker:27-cli` kullanmali |
| `denied: requested access...` | Imaj yolu elle yazilmis | `$CI_REGISTRY_IMAGE` kullandirin |
| `jest: not found` | node_modules gecmemis | `needs` ya da `cache` yapilandirmasi |
| Tests sekmesi bos | junit yolu yanlis | `api/reports/junit.xml` |
| Build "no space left" | Runner diski dolu | `docker system prune -af` |

### Modül 4 — Bozuk pipeline atölyesi

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `uygula.sh` calismiyor | Calisma agaci kirli | `--geri-al` ya da `git stash` |
| Vaka 2 hatasi cikmiyor | Modul 3'te cache'e gecilmis | Betik dosyayi degistirir; pipeline'i yeniden tetikleyin |
| Katilimci sinifi karistiriyor | Normal | Sinif adini soylemeden once "hangi komutu calistirdin" diye sorun |

**Ipucu verme sirasi:** once "log'u sondan basa oku", sonra
"ayni komut yerelde calisiyor mu", en son "bir onceki pipeline'dan
bu yana ne degisti".

---

## Gun 5

### Modül 1 — Test entegrasyonu

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Coverage rozeti yok | Regex yanlis kopyalanmis | Tirnak isaretleri dahil kopyalatin |
| Test dusunce artifact yok | `when: always` eksik | Ekletin |
| Katilimci testi siliyor | Yanlis refleks | "Test is kuralini soyluyor; kural degistiyse test guncellenir" |

### Modül 2 — SonarQube

| Belirti | Kok neden | Mudahale |
|---|---|---|
| "You're not authorized to run analysis" | Token yanlis | Yeni token uretip degiskeni guncelleyin |
| "Project not found" | projectKey uyusmuyor | SonarQube key'i `$CI_PROJECT_PATH_SLUG` ile ayni olmali |
| Coverage yuzde 0 | lcov raporu gitmemis | `test:birim` artifact'i ve `-Dsonar...lcov` parametresi |
| New Code bos | Sig klon | `GIT_DEPTH: "0"` |

**projectKey uyusmazligi bu gunun en sik hatasidir.** Katilimcilara
projeyi olustururken key'i `egitim-<katilimci>-ctech-store` yazdirin ve
`$CI_PROJECT_PATH_SLUG` degerinin de bu oldugunu pipeline log'unda gosterin.

### Modül 3 — Quality gate

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Kapi hep yesil | Kapi projeye bagli degil | Project Settings > Quality Gate |
| "timed out waiting for quality gate" | Analiz kuyrukta | `timeout=300`; SonarQube yuku |
| Build kapiya ragmen calisti | `needs` eksik | build job'larina `needs: [kalite:sonarqube]` |

### Modül 4 — Kalite yönetişimi ve artifact akışı

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `workflow` sonrasi pipeline calismıyor | Kurallar dar | Uc `if` satiri da olmali |
| Korumali dala push edilebiliyor | Kullanici Owner | Owner korumayi asar; Maintainer'a dusurun |
| "Pipelines must succeed" secilemiyor | Hic pipeline yok | Once bir pipeline calistirin |

---

## Gun 6

### Modül 1 — Envanter ve ad-hoc komutlar

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `UNREACHABLE ... publickey` | Anahtar izni ya da yolu | `chmod 600 ~/.ssh/ctech_lab` |
| `UNREACHABLE ... refused` | Container kapali | `docker start ctech-app1 ctech-app2` |
| "Could not load 'yaml' callback plugin" | Eski ayar anahtari | `callback_result_format = yaml` |
| `ansible.cfg` yok sayiliyor | Yanlis dizin | `cd ~/ctech-store/ansible` |

### Modül 2 — Playbook ve idempotency

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Ikinci calistirmada `changed` var | `command`/`shell` gorevi | `creates`, `changed_when` ya da dogru modul |
| `apt` "Could not get lock" | Es zamanli apt | Bekletin |
| `--check` modunda hata | Modul check desteklemiyor | `check_mode: false` |

### Modül 3 — Role, Vault ve kademeli dağıtım

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Artifact bulunamadi | Paket uretilmedi | Adim 2'yi tekrarlattirin |
| `unarchive` her seferinde changed | `creates` yok | Ekletin |
| Servis basliyor, oluyor | `ExecStart` yolu | `docker exec ctech-app1 journalctl -u ctech-api -n 30` |
| `/ready` 503 | `ctech-db`/`ctech-cache` kapali | `docker ps` |

### Modül 4 — Ön kontrol, duman testi, geri alma

| Belirti | Kok neden | Mudahale |
|---|---|---|
| "Could not resolve hostname ctech-app1" | Runner `ctech-lab` aginda degil | Runner'i `--docker-network-mode ctech-lab` ile yeniden kaydedin |
| "Permission denied (publickey)" | `DEPLOY_SSH_KEY` File tipi degil | Degisken tipini **File** yapin |
| "Load key: error in libcrypto" | Anahtar sonunda yeni satir yok | Degeri yeniden yapistirin |
| `deploy:sunucu` gorunmuyor | `rules` main disinda gizliyor | main dalinda calistirin |

**Runner ag modu Gun 4'te ayarlanmis olmali.** Gun 6'da fark edilirse
runner'i yeniden kaydetmek gerekir; 10 dakika kaybettirir.

---

## Gun 7

### Modül 1 — Cluster ve uzlaştırma döngüsü

| Belirti | Kok neden | Mudahale |
|---|---|---|
| "Dugum Ready durumuna gecmedi" | Kurulum yarim | `sudo journalctl -u k3s -n 50` |
| `kubectl` connection refused | Kubeconfig yok | Betigi tekrar calistirin |
| metrics-server Running degil | Bellek yetersiz | Baska container'lari kapatin |
| Registry testi ErrImagePull | `registries.yaml` yok ya da hosts eksik | Dosyayi kontrol edin, `sudo systemctl restart k3s` |

### Modül 2 — Workload nesneleri

| Belirti | Kok neden | Mudahale |
|---|---|---|
| ImagePullBackOff | Imaj yolunda kullanici adi yanlis | `kubectl describe pod` |
| Urun listesi bos | `emptyDir`, pod yeniden olusmus | Normaldir; Gun 8'de PVC gelecek |
| `nslookup api` calismiyor | Yanlis namespace | `kubectl config set-context --current --namespace=ctech` |

### Modül 3 — Service ve Ingress

| Belirti | Kok neden | Mudahale |
|---|---|---|
| NodePort yanit vermiyor | Servis olusmamis | `kubectl get svc web-nodeport` |
| Ingress 404 | Host basligi eslesmiyor | `-H "Host: ctech.local"` |
| Selector duzeltildi, hala calismiyor | Tarayici onbellegi | `curl` ile test ettirin |

### Modül 4 — Bozuk manifest atölyesi

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Vaka 1'de hata gorulmedi | Cikti kaydirildi | Terminali yukari kaydirtin |
| Vaka 2 mesaji dokumandan farkli | Ortama gore degisir | Mesaji degil, hangi asamada takildigini okutun |
| Vaka 4 ve 5 karistiriliyor | Ayni belirti | `lastState.terminated.reason` alanini gosterin |

**Ipucu merdiveni:** 5. dakikada "hangi komut ise yaramadi", 8. dakikada
"container hic basladi mi", 10. dakikada dogrudan cozum dosyasindaki
tek cumlelik teshis.

---

## Gun 8

### Modül 1 — Konfigürasyon, secret ve probe

| Belirti | Kok neden | Mudahale |
|---|---|---|
| ConfigMap degisti, pod eski deger | `envFrom` otomatik yenilemez | `kubectl rollout restart` |
| Pod hic hazir olmuyor | startupProbe butcesi kisa | `period x threshold > acilis suresi` |
| `patch` "path does not exist" | Probe henuz yok | Once `apply` |

**Agresif probe adimi (adim 5) bilerek zarar verir.** Katilimcilarin
adim 6'yi atlamadigindan emin olun; atlarlarsa gun boyu pod'lari restart olur.

### Modül 2 — Kaynak yönetimi ve storage

| Belirti | Kok neden | Mudahale |
|---|---|---|
| HPA `<unknown>` | `requests` yok | HPA yuzdeyi request uzerinden hesaplar |
| PVC Pending | StorageClass ya da yer yok | `kubectl describe pvc` |
| postgres Pending (PVC sonrasi) | Eski pod PVC'yi tutuyor | `strategy: Recreate` |
| OOMKilled olmuyor | Istenen bellek az | `mb` degerini artirin |
| Yuk HPA'yi tetiklemiyor | Debug uc noktalari kapali | ConfigMap'te acin ve restart edin |

### Modül 3 — RBAC ve ağ izolasyonu

| Belirti | Kok neden | Mudahale |
|---|---|---|
| `can-i` her seye yes | `--as` unutulmus | Komutu kopyalatin |
| NetworkPolicy etkisiz | CNI desteklemiyor | k3s destekler; `kubectl get netpol` ile dogrulayin |
| Politika sonrasi web erisilemiyor | `web-disari-acik` uygulanmamis | Dort politikanin da varligini kontrol edin |

### Modül 4 — Helm ile paketleme

| Belirti | Kok neden | Mudahale |
|---|---|---|
| "nodePort ... already allocated" | Eski `k8s/` manifestleri duruyor | `kubectl delete -f k8s/` |
| "template: nil pointer" | values.yaml'de anahtar yok | `helm template` ile satiri bulun |
| `--wait` zaman asimi | Pod hazir olmuyor | `kubectl get pods` |
| Imaj cekilemiyor | `imaj.proje` degistirilmedi | values.yaml'i kontrol edin |

**NodePort catismasi bu labin bilinen tuzagidir.** Adim 6'yi vurgulayin.

---

## Gun 9

### Modül 1 — Deployment stratejileri

| Belirti | Kok neden | Mudahale |
|---|---|---|
| "image not found" | Pipeline imaji uretmedi | Pipeline'in bitmesini bekletin |
| Istek ureteci hep X basiyor | NodePort erisilemiyor | Once `curl` ile elle deneyin |
| v3 pod'lari Running | `FEATURE_FLAGS_URL` tanimli | ConfigMap'i kontrol edin |
| `--force-with-lease` reddedildi | Dal korumali | `git revert` kullandirin |

### Modül 2 — GitOps

**Bu gunun en riskli labi budur.**

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Application `Unknown` | Depoya erisilemiyor | `kubectl -n argocd logs deploy/argocd-repo-server | tail -20` |
| "authentication required" | Repo secret'i etiketsiz | `argocd.argoproj.io/secret-type=repository` etiketi zorunlu |
| `OutOfSync`, "port already allocated" | Eski Helm release / manifestler | `helm uninstall ctech -n ctech` |
| Argo CD pod'lari Pending | Bellek yetersiz | `kubectl -n ctech scale deploy --all --replicas=1` |
| gitops job 403 | Token kapsami dar | `api` kapsamli token gerekir |

**Bellek uyarisi:** 8 GB makinede Argo CD + izleme yigini + uygulama
sikisir. Gun 10'a gecmeden Argo CD'yi kapatabilirsiniz:
`kubectl -n argocd scale deploy --all --replicas=0`

### Modül 3 — DevSecOps kavramlar

| Belirti | Kök neden | Müdahale |
|---|---|---|
| "Bu lab boş, kod yok" | Belge yazmanın işi sayılmaması | Modül 4'ün bütün gerekçesinin burada üretildiğini söyleyin |
| Tehdit modeli genel cümlelerle dolduruluyor | Somutlaştırma yapılmamış | "Hangi uç nokta, hangi koşulda?" diye sordurun |
| Bulgu politikasında istisna kuralı yok | En kolay atlanan bölüm | Modül 4'te `.trivyignore` yazarken bunun gerekeceğini hatırlatın |
| Katmanların hepsi aynı şeyi yakalıyor sanılıyor | Ayrım kurulmamış | `PAYMENT_API_KEY` örneğini yaptırın: hangi katman bulur, hangileri bulmaz |

### Modül 4 — Güvenlik kontrolleri

| Belirti | Kok neden | Mudahale |
|---|---|---|
| gitleaks bir sey bulmuyor | `.gitignore` dosyayi disliyor | `--no-gitignore` deneyin |
| `npm install` sonrasi test dusuyor | Kirici yukseltme | Surumleri tek tek deneyin |
| `.trivyignore` yok sayiliyor | Dosya depo kokunde degil | Yerini kontrol edin |
| Imaj taramasi hala kirmizi | Gun 3'teki `apk upgrade` yok | `grep 'apk.*upgrade' api/Dockerfile` |

---

## Gun 10

### Modül 1 — Log toplama

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Loki uzun sure hazir degil | Ilk acilis | 2-3 dakika bekletin |
| Promtail CrashLoopBackOff | hostPath erisimi | `runAsUser: 0` gerekli |
| `component` etiketi yok | JSON ayristirma calismadi | `cri` asamasi ilk sirada olmali |
| Loki bellek yiyor | Saklama uzun | `retention_period` dusurun |

### Modül 2 — Olay senaryosu

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Hic 500 gorulmuyor | Ariza baslatilmadi | `baslat.sh` calistirin |
| Katilimci veri tabaninda kaybolmus | Beklenen davranis | 30. dakikada ipucu merdivenine gecin |
| Correlation id izinde tek satir | Tek pod'a bakiliyor | `--prefix` ile tum pod'lar |

**Ipucu merdiveni** `senaryolar/olay-senaryosu/cozum.md` icinde tablo halinde.
Sirayla verin, atlamayin.

### Modül 3 — Metrikler ve Prometheus

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Yalnizca prometheus hedefi var | Annotation yok | `api.izleme.etkin=true` |
| Hedef `down` | Yanlis port | Annotation `port: "3000"` |
| Sorgu bos | Yeterli ornek yok | Birkac istek attirip 15 sn bekletin |
| RBAC "cannot list pods" | ClusterRole eksik | `kubectl apply -f k8s/izleme/10-prometheus-rbac.yaml` |

### Modül 4 — Dashboard, alarm ve kapanış

| Belirti | Kok neden | Mudahale |
|---|---|---|
| Veri kaynagi yok | ConfigMap monte edilmedi | `kubectl describe pod -l app=grafana` |
| Pano listede yok | Saglayici yolu yanlis | `/var/lib/grafana/dashboards` |
| Log paneli bos | Loki adresi kisa yazilmis | Tam ad: `loki.izleme.svc.cluster.local` |
| Alarm pending kaliyor | `for` suresi | Bekletin |
| Grafana CrashLoop | Pano JSON'u bozuk | `python3 -m json.tool` ile dogrulatin |

---

## Genel mudahale kurallari

1. **Iki dakika kurali.** Bir katilimci iki dakikadan uzun takildiysa
   yanina gidin. Sinif ilerlerken tek kisiyle ugrasmayin.
2. **Once dogrula.sh.** Sorun tarifi belirsizse once `dogrula.sh` calistirtin;
   `FAIL` satiri size nereye bakacaginizi soyler.
3. **Cozumu vermeyin, komutu verin.** "Log'un sonuna bak" demek,
   "sorun su" demekten daha ogreticidir.
4. **Yetismiyorsa baslangic betigi.** Bes dakikadan uzun surecek her
   toparlama icin `gun-N-baslangic.sh` kullanin.
5. **Ortak hatayi sinifa duyurun.** Uc kisi ayni hatayi yaptiysa durun
   ve tahtada anlatin.

---

## Sessiz arızalar — bu paketin kasıtlı tuzakları

Bunlar hata değildir, keşfedilmek üzere bırakılmıştır. Ortak özellikleri:
**hiçbiri log üretmez, hiçbiri hata mesajı vermez.** Erken söylemeyin.

| Tuzak | Nerede | Belirti | Doğru teşhis yolu |
|---|---|---|---|
| `--check` modunda salt okunur görevlerin atlanması | Gun 6 Modul 2, M4 | Ön kontrol her şeye `ok` diyor ama hiçbir şey kontrol etmiyor | `--check` çıktısındaki `skipping:` satırlarını saydırın |
| NetworkPolicy'nin yük üreticiyi kesmesi | Gun 8 Modul 3 adım 7 | HPA hiç ölçeklenmiyor, hata yok | `get netpol` + pod label'larını karşılaştırın |
| NetworkPolicy'nin Prometheus'u kesmesi | Gun 10 Modul 3 adım 4 | Hedefler `down`, `context deadline exceeded` | Uygulamanın sağlıklı olduğunu kanıtlayın, sonra ağa bakın |
| Strategic merge patch'in selector'ı birleştirmesi | Gun 9 Modul 1 adım 7 | `patch svc` çalıştı ama trafik değişmedi | `get svc -o jsonpath='{.spec.selector}'` ile gerçek değeri gösterin |
| Blue/green label'ının Helm pod'larıyla çakışması | Gun 9 Modul 1 adım 6 | Canary oranı tutmuyor | `get endpoints` sayısını pod sayısıyla karşılaştırın |
| Helm chart'ının RBAC/NetworkPolicy'yi kapsamaması | Gun 8 Modul 4 adım 8 | Namespace silinip kurulunca izolasyon gitmiş | `get netpol` boş döner; chart kapsamını tartıştırın |
| Correlation ID'nin Loki'de label olmaması | Gun 10 Modul 1 adım 7 | "Neden `{correlation_id=...}` çalışmıyor" | Kardinalite hesabını yaptırın: günde kaç stream? |

## Genel müdahale kuralı — bu tuzaklar için

Katılımcı takıldığında **cevabı vermeyin, soruyu daraltın**:

1. "Uygulamanın kendisi sağlıklı mı? Bunu nasıl kanıtlarsın?"
2. "Sağlıklıysa sorun ikisinin arasında. Arada ne var?"
3. "O katmanı en son ne zaman değiştirdin?"

Üç soru, bu paketteki sessiz arızaların hepsini çözer.
