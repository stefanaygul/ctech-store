# Gün 7 · Modül 4 — Sorun giderme pratiği
## Lab: Beş bozuk manifest üzerinde teşhis

**Süre:** 45 dk · **Ön koşul:** Modül 3 labı

### Modülden hatırlayın

- Kubernetes'te sorun gidermek **belirtiden komuta** eşleme işidir. Aynı komutu her seferinde çalıştırmak değil, doğru komutu seçmek.
- **`describe`** olayları (`Events`) gösterir — scheduler, kubelet ve controller ne demiş.
- **`logs`** uygulamanın kendi çıktısı. Yeniden başlamış bir container için `--previous` şart.
- **`get events`** namespace genelinde ne olduğunu zaman sırasıyla verir.
- Bazı arızalarda **hiçbir şey hatalı görünmez** — Service selector uyuşmazlığı gibi. Orada `get endpoints` tek ipucudur.

### Ne yapacaksınız

Beş vaka uygulayacak, her birinde önce teşhis koyup sonra düzelteceksiniz.
Amaç düzeltmek değil, **hangi belirtide hangi komuta bakıldığını** öğrenmek.

### Başlamadan önce

```bash
kubectl get nodes && kubectl -n ctech get pods
```

### Çalışma yöntemi

Her vaka için şu dört adımı **sırayla** uygulayın ve hangi adımda ipucunun
ortaya çıktığını not edin:

```bash
1. kubectl -n ctech-bozuk get pods
2. kubectl -n ctech-bozuk describe pod <pod-adi>     # Events en altta
3. kubectl -n ctech-bozuk logs <pod-adi>             # gerekirse --previous
4. kubectl -n ctech-bozuk exec -it <pod-adi> -- sh
```

Bir adım daha var, üçüncü vakada işinize yarayacak:

```bash
5. kubectl -n ctech-bozuk get endpoints
```

### Kurallar

- `senaryolar/bozuk-manifest/cozumler/` klasörüne **bakmayın**. Orası eğitmen içindir.
- Düzeltmeyi `bozuk.yaml` üzerinde yapın, yeni dosya yazmayın.
- Vaka başına yaklaşık 8 dakikanız var. Takılırsanız eğitmenden ipucu isteyin.

### Adımlar

#### 0. Çalışma kâğıdını hazırlayın

`k8s/TESHIS-NOTU.md` dosyası açın ve her vaka için doldurun:

```markdown
## Vaka N
- Belirti (ne gördüm):
- Hangi komut ipucu verdi:
- Kök neden:
- Düzeltme:
- Bu belirtiyi bir daha görürsem ilk bakacağım yer:
```

Bu dosya labın çıktısıdır ve doğrulama betiği onu arar.

#### 1. Vakayı uygulayın

```bash
cd ~/lab
KATILIMCI=<kullanıcı-adınız>
sed "s|KATILIMCI|${KATILIMCI}|g" senaryolar/bozuk-manifest/vaka-1/bozuk.yaml | kubectl apply -f -
```

#### 2. Teşhis koyun

Dört adımı sırayla uygulayın. **Düzeltmeden önce** çalışma kâğıdına
"kök neden" satırını yazın. Yazmadan düzeltmeye geçerseniz labın amacı kaçar.

#### 3. Düzeltin ve doğrulayın

`bozuk.yaml` üzerinde düzeltip tekrar uygulayın:

```bash
sed "s|KATILIMCI|${KATILIMCI}|g" senaryolar/bozuk-manifest/vaka-1/bozuk.yaml | kubectl apply -f -
kubectl -n ctech-bozuk get pods
```

#### 4. Vakayı kaldırın ve sonrakine geçin

```bash
sed "s|KATILIMCI|${KATILIMCI}|g" senaryolar/bozuk-manifest/vaka-1/bozuk.yaml | kubectl delete -f - --ignore-not-found
```

Vaka 2'den 5'e aynı döngüyü tekrarlayın. Zorluk artıyor.

#### 5. Belirti-komut tablosunu doldurun

Beş vaka bittikten sonra `k8s/TESHIS-NOTU.md` sonuna şu tabloyu ekleyin ve
kendi deneyiminizle doldurun:

| Belirti | İlk bakılacak | İkinci bakılacak | Tipik kök neden |
|---|---|---|---|
| `kubectl apply` hata veriyor, pod hiç yok | | | |
| `ImagePullBackOff` | | | |
| `CrashLoopBackOff` | | | |
| `OOMKilled` | | | |
| `Pending` | | | |
| Pod `Running` ama Service yanıt vermiyor | | | |
| `Running` ama `READY 0/1` | | | |

Son iki satırı bugünkü vakalar kapsamıyor — Gün 8'de probe'ları öğrendikten
sonra döneceksiniz.

#### 6. Temizleyin

```bash
kubectl delete namespace ctech-bozuk
```

#### 7. Commit edin

```bash
cd ~/ctech-store
git add k8s/TESHIS-NOTU.md
git commit -m "docs(k8s): teshis notlari ve belirti-komut tablosu"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-07/dogrula.sh 4
```

Şunlara cevap verebilmelisiniz:

1. `kubectl logs` boş dönüyor ve pod yeniden başlamış. Ne yaparsınız?
2. `describe pod` çıktısında en çok bilgi hangi bölümdedir?
3. Pod'lar `Running`, log temiz, ama Service yanıt vermiyor. İlk komutunuz ne?
4. `OOMKilled` ile `CrashLoopBackOff` belirtilerini nasıl ayırt edersiniz?
5. Bu beş vakadan hangisi `kubectl apply` aşamasında yakalanabilirdi ve nasıl?

### Takılırsanız

| Belirti | İlk bakılacak yer |
|---|---|
| Pod listede hiç yok | `kubectl apply` çıktısını tekrar okuyun; nesne oluşmamış olabilir |
| `Pending` | `describe pod` → `Events` → scheduler mesajı |
| `ImagePullBackOff` | `describe pod` → `Events` → registry adı ve kimlik doğrulama |
| `CrashLoopBackOff` | `logs --previous` |
| `OOMKilled` | `describe pod` → `Last State` → `Reason` |
| `Running` ama erişilemiyor | `get endpoints` |

### Bitirdiyseniz

**Gün sonu çıktısı:** Cluster üzerinde çalışan, dışarıdan erişilebilen bir
uygulamanız ve bir teşhis not defteriniz var.

Yarın bu uygulamayı üretime hazır hale getireceksiniz: konfigürasyonu
manifestten ayıracak, sağlık kontrolü ekleyecek, kaynak sınırı koyacak,
kalıcı disk bağlayacak ve Helm ile paketleyeceksiniz.

Erken bitirdiyseniz: kendiniz bir altıncı vaka yazın — bir başkasının
teşhis etmesi gereken, tek satırlık bir hata içeren manifest. Belirtinin
kök nedeni doğrudan göstermemesine dikkat edin.
