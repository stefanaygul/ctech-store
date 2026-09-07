# Gün 9 · Modül 1 — Deployment stratejileri ve pipeline'dan deploy
## Lab: Rolling update, rollback, blue/green ve canary

**Süre:** 45 dk · **Ön koşul:** Gün 8 tamamlanmış, uygulama Helm ile çalışıyor

### Modülden hatırlayın

- **Rolling update** varsayılandır: pod'lar kademeli değişir. `maxUnavailable` ve `maxSurge` hızı ve riski belirler.
- **Blue/green** iki tam ortam tutar; geçiş Service selector'ını değiştirmektir. Geri alma anlıktır, maliyeti iki kat kaynaktır.
- **Canary** yeni sürüme trafiğin küçük bir yüzdesini verir. En ucuz hali replica oranıdır; hassas kontrol için service mesh gerekir.
- **Feature flag** dağıtımı yayınlamaktan ayırır: kod üretimde durur ama kapalıdır.
- **Geriye uyumlu migration** olmadan hiçbir strateji güvenli değildir. Rollback kodu geri alır, veri şemasını almaz.

### Ne yapacaksınız

Dört stratejiyi de canlı deneyeceksiniz. Bozuk bir sürüm dağıtıp rolling
update'in kesinti üretip üretmediğini ölçecek, sonra blue/green ve canary
ile aynı geçişi yapıp farkı göreceksiniz.

### Başlamadan önce

```bash
kubectl -n ctech get pods
curl -s http://localhost:30080/ -o /dev/null -w '%{http_code}\n'
```

### Adımlar

#### 1. v2 sürümünü üretin

```bash
cd ~/ctech-store
./surumler/surum-uygula.sh v2
git diff --stat
```

Yalnızca sürüm bilgisi ve tema değişti; API sözleşmesi aynı. Bu bilerek
böyle: strateji farkını görmek için uygulamanın kendisinin değişmesi gerekmiyor.

İmajı derleyip registry'ye itin:

```bash
git add -A && git commit -m "feat(ui): v2 tema"
git push origin main
```

Pipeline `v2` etiketli imajı üretecek. Bitmesini bekleyin.

#### 2. İstek üreticiyi başlatın

Kesinti ölçmek için sürekli istek atan bir araç:

```bash
./araclar/istek-uret.sh &
```

Her saniye `/api/version` çağırır, HTTP kodunu ve sürümü kaydeder.
Sonunda özet basar.

#### 3. Rolling update ile geçin

```bash
helm upgrade ctech helm/ctech-store -n ctech --set api.etiket=v2
kubectl -n ctech rollout status deploy/ctech-api
```

İstek üreticinin çıktısını izleyin: sürüm `1.0.0`'dan `2.0.0`'a **kademeli**
geçer. Bir süre ikisi de yanıt verir.

**Bu önemli bir sonuçtur:** rolling update sırasında iki sürüm aynı anda
canlıdır. API sözleşmesi değişseydi, eski istemci yeni pod'a ya da tersi
düşebilirdi.

```bash
kubectl -n ctech rollout history deploy/ctech-api
```

#### 4. Bozuk sürümü dağıtın

```bash
./surumler/surum-uygula.sh v3-bozuk
git add -A && git commit -m "feat: v3" && git push origin main
```

`v3-bozuk` açılışta veri tabanı bağlantısını yanlış kuruyor ve `/ready`
asla `READY` dönmüyor.

```bash
helm upgrade ctech helm/ctech-store -n ctech --set api.etiket=v3
kubectl -n ctech rollout status deploy/ctech-api --timeout=120s
kubectl -n ctech get pods -l app=api
```

`rollout status` zaman aşımına uğrar. Pod'lar `Running` ama `READY 0/1`.

**Kesinti oldu mu?** İstek üreticiye bakın. Olmadı — çünkü readiness probe
yeni pod'ları endpoint listesine hiç almadı ve rolling update
`maxUnavailable` sayesinde eski pod'ları düşürmedi.

Readiness probe olmasaydı ne olurdu? Eski pod'lar sırayla silinir, yerlerine
gelen bozuk pod'lar trafiğe açılır ve servis tamamen düşerdi.

```bash
kubectl -n ctech describe deploy ctech-api | grep -A5 "Conditions"
```

#### 5. Geri alın

```bash
helm rollback ctech -n ctech
kubectl -n ctech rollout status deploy/ctech-api
kubectl -n ctech get pods -l app=api
```

İstek üreticiyi durdurun ve özeti okuyun:

```bash
kill %1
```

**Çalışma kâğıdına yazın:** Kaç istek başarısız oldu? Rolling update'in bu
senaryoda sizi koruyan iki mekanizması neydi?

#### 6. Blue/green kurun

Şimdi aynı geçişi farklı bir stratejiyle yapın.

`k8s/90-mavi-yesil.yaml` yazın. Üç nesne:

| Nesne | İçerik |
|---|---|
| `Deployment` `api-mavi` | 2 replica, imaj `:v1`, label `app: api-surum, surum: mavi` |
| `Deployment` `api-yesil` | 2 replica, imaj `:v2`, label `app: api-surum, surum: yesil` |
| `Service` `api-canli` | selector `app: api-surum, surum: mavi` |

Env için Helm'in ürettiği ConfigMap ve Secret'ı kullanın
(`ctech-api-ayar`, `ctech-api-gizli`).

> Label olarak `app: api` **kullanmayın**. Helm'in kurduğu pod'lar da o
> label'a sahip ve Service ikisini birden toplar. Selector'ın beklediğinizden
> fazlasını eşleştirmesi, bu labın en sık hatasıdır.

```bash
kubectl apply -f k8s/90-mavi-yesil.yaml
kubectl -n ctech rollout status deploy/api-mavi
kubectl -n ctech rollout status deploy/api-yesil
```

İki ortam da ayakta ama trafik yalnızca maviye gidiyor:

```bash
kubectl -n ctech run bg --rm -i --restart=Never --image=curlimages/curl:8.11.1 --labels='app=web' -- \
  curl -s http://api-canli:3000/api/version
```

`"version":"1.0.0"` görmelisiniz.

#### 7. Yeşile geçin ve anında geri alın

**Selector'ı tamamen değiştirmek için JSON patch kullanın.** Varsayılan
strategic merge patch haritayı *birleştirir*; `surum: mavi` yerinde kalır ve
hiçbir şey değişmez:

```bash
kubectl -n ctech patch svc api-canli --type=json \
  -p '[{"op":"replace","path":"/spec/selector","value":{"app":"api-surum","surum":"yesil"}}]'

kubectl -n ctech run bg2 --rm -i --restart=Never --image=curlimages/curl:8.11.1 --labels='app=web' -- \
  curl -s http://api-canli:3000/api/version
```

`"version":"2.0.0"`. **Geçiş anlık oldu, tek bir alan değişti.**

Geri alın:

```bash
kubectl -n ctech patch svc api-canli --type=json \
  -p '[{"op":"replace","path":"/spec/selector","value":{"app":"api-surum","surum":"mavi"}}]'
```

| | Rolling update | Blue/green |
|---|---|---|
| Geçiş süresi | Pod sayısına bağlı, dakikalar | Anlık |
| Geri alma süresi | Yeni rollout, dakikalar | Anlık |
| Kaynak maliyeti | +`maxSurge` kadar | **İki kat** |
| İki sürüm aynı anda canlı | Evet, geçiş boyunca | Hayır |
| Veri tabanı şeması | İki sürümü de desteklemeli | İki sürümü de desteklemeli |

Son satır ikisi için de geçerlidir ve en çok atlanan noktadır.

#### 8. Canary yapın

Aynı Service'i her iki sürüme açın; trafik replica oranına göre bölünür:

```bash
kubectl -n ctech patch svc api-canli --type=json \
  -p '[{"op":"replace","path":"/spec/selector","value":{"app":"api-surum"}}]'
kubectl -n ctech scale deploy api-mavi --replicas=9
kubectl -n ctech scale deploy api-yesil --replicas=1
kubectl -n ctech rollout status deploy/api-mavi
```

60 istek atıp dağılımı sayın:

```bash
kubectl -n ctech run kanarya --rm -i --restart=Never --image=curlimages/curl:8.11.1 --labels='app=web' -- \
  sh -c 'for i in $(seq 1 60); do curl -s http://api-canli:3000/api/version; echo; done' \
  | grep -o '"version":"[^"]*"' | sort | uniq -c
```

Beklenen: yaklaşık %90 v1, %10 v2.

Kanaryayı büyütün:

```bash
kubectl -n ctech scale deploy api-mavi --replicas=5
kubectl -n ctech scale deploy api-yesil --replicas=5
```

**Bu yöntemin sınırı:** trafik oranını replica sayısıyla ayarlıyorsunuz.
%1 kanarya için 99 pod gerekir. Gerçek yüzde kontrolü, oturum yapışkanlığı
ve başlık tabanlı yönlendirme için service mesh (Istio, Linkerd) ya da
Argo Rollouts gerekir.

**Çalışma kâğıdına yazın:** Kanaryanın "başarılı" olduğuna nasıl karar
verirsiniz? Hangi metriğe, ne kadar süre bakarsınız?

#### 9. Feature flag ile karşılaştırın

Gün 8'de `ozellik-bayraklari` ConfigMap'ini dosya olarak bağlamıştınız.
Şimdi ne işe yaradığı görünüyor:

```bash
kubectl -n ctech get configmap ctech-ozellik-bayraklari -o jsonpath='{.data.ozellikler\.json}'; echo
```

| | Deployment stratejisi | Feature flag |
|---|---|---|
| Neyi kontrol eder | Hangi **kod** çalışıyor | Hangi **davranış** açık |
| Geri alma | Yeni rollout ya da selector değişimi | Bayrağı kapat |
| Hız | Saniyeler-dakikalar | Anında |
| Kullanıcı bazlı ayrım | Zor | Kolay |
| Risk | Eski kod tamamen gider | **Ölü kod birikir** |

Feature flag'ler temizlenmezse teknik borç olur. Her bayrağın bir sahibi ve
bir son kullanma tarihi olmalıdır.

#### 10. Geriye uyumlu migration konuşması

`products` tablosuna zorunlu bir sütun eklediğinizi düşünün:

```sql
ALTER TABLE products ADD COLUMN kategori TEXT NOT NULL;
```

v2 bu sütunu yazıyor, v1 bilmiyor. Rolling update sırasında ikisi de canlı.
v1'in yaptığı `INSERT` başarısız olur.

Güvenli sıra **üç adımdır**:

| Adım | Ne yapılır | Hangi sürümler canlı olabilir |
|---|---|---|
| 1 | Sütunu **nullable** ekle, kimse yazmıyor | v1 |
| 2 | v2'yi dağıt: hem yazar hem eskisini tolere eder | v1 ve v2 |
| 3 | v1 tamamen gittikten sonra `NOT NULL` yap | v2 |

Kural: **şema değişikliği ile kod değişikliği aynı dağıtımda olmaz.**
Rollback kodu geri alır, `ALTER TABLE`'ı almaz.

`k8s/MIGRATION-NOTU.md` dosyasına kendi uygulamanız için bu üç adımı yazın:
`orders` tablosuna `indirim_kodu` sütunu eklemek istiyorsunuz, hangi sırayla
yaparsınız?

#### 11. Temizleyin ve commit edin

```bash
kubectl -n ctech delete -f k8s/90-mavi-yesil.yaml
cd ~/ctech-store
git add k8s/
git commit -m "feat(k8s): mavi-yesil ve kanarya manifestleri, migration notu"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-09/dogrula.sh 1
```

Şunlara cevap verebilmelisiniz:

1. Bozuk sürüm dağıttınız ama kesinti olmadı. Hangi iki mekanizma sizi korudu?
2. Blue/green'in geri alması neden anlık? Bedeli ne?
3. `patch svc` ile selector değiştirirken neden `--type=json` gerekti?
4. %1 kanarya için replica oranıyla kaç pod gerekir?
5. Feature flag hangi durumda deployment stratejisinden daha uygundur?
6. Rollback yaptınız ama uygulama hâlâ bozuk. Şemaya ne olmuş olabilir?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| Service selector değişti, trafik değişmedi | Strategic merge patch kullandınız; `--type=json` gerekir |
| Canary'de beklenenden fazla sürüm görünüyor | Selector Helm'in pod'larını da topluyor; label'ı ayırın |
| `rollout status` takılı | Yeni pod'lar readiness geçmiyor; `describe pod` |
| `helm rollback` sonrası eski imaj gelmedi | `--set` ile verdiğiniz değer bir sonraki upgrade'de de gerekir |
| İstek üretici hep `000` | NetworkPolicy engelliyor; pod'a `app=web` label'ı verin |

### Bitirdiyseniz

Bir sonraki labda dağıtımı GitOps'a devredeceksiniz.

Erken bitirdiyseniz: `ctech-api` Deployment'ına `strategy.rollingUpdate`
altında `maxUnavailable: 0` ve `maxSurge: 1` yazın. Rolling update'in
davranışının nasıl değiştiğini istek üreticiyle ölçün.
