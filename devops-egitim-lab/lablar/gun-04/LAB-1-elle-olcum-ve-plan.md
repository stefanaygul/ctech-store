# Gün 4 · Modül 1 — CI/CD kavramları ve pipeline anatomisi
## Lab: Elle yapılanı ölçün, pipeline'ı planlayın

**Süre:** 30 dk · **Ön koşul:** Gün 3

### Modülden hatırlayın

- **Continuous Integration:** her değişiklik ana dala sık aralıklarla
  birleştirilir ve otomatik doğrulanır.
- **Continuous Delivery:** her değişiklik dağıtılabilir durumdadır;
  dağıtım kararı insandadır.
- **Continuous Deployment:** kontrolleri geçen her değişiklik otomatik dağıtılır.
- Pipeline aşamaları: checkout, build, test, statik analiz, paketleme,
  image build, tarama, publish, deploy.
- **Fail fast:** en hızlı ve en çok bilgi veren kontrol en başa konur.
- Reproducible build: aynı girdi her zaman aynı çıktıyı üretir.
  Lock dosyası ve sabit imaj etiketi bunun içindir (Gün 1 Modül 3).

### Ne yapacaksınız

Pipeline yazmadan önce **elle ne yaptığınızı ölçeceksiniz**. Sonra bu
adımları aşamalara bölüp bir plan yazacaksınız. Lab 3'te bu planı
YAML'e çevireceksiniz.

Otomatikleştirmeden önce ölçmeyen ekipler yanlış şeyi otomatikleştirir.

### Başlamadan önce

```bash
cd ~/ctech-store
git status --short
docker images ctech-api:v3 --format '{{.Size}}'
```

### Adımlar

#### 1. Elle yaptığınız işi ölçün (12 dk)

Bugüne kadar bir değişikliği registry'ye çıkarmak için şunları yaptınız.
Her birini **süresini ölçerek** tekrar yapın.

```bash
cd ~/ctech-store

echo "--- 1. bagimliliklar ---"
time (cd api && npm ci >/dev/null 2>&1)

echo "--- 2. testler ---"
time (cd api && npm test >/dev/null 2>&1)

echo "--- 3. imaj build (onbellekli) ---"
touch api/src/index.js
time docker build -q -t ctech-api:olcum api >/dev/null

echo "--- 4. imaj build (onbelleksiz) ---"
time docker build -q --no-cache -t ctech-api:olcum api >/dev/null

echo "--- 5. registry'ye push ---"
IMAJ=registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/api
docker tag ctech-api:olcum "$IMAJ:olcum"
time docker push -q "$IMAJ:olcum" >/dev/null
```

Süreleri tabloya yazın:

| Adım | Süre | Otomatikleşince ne değişir |
|---|---|---|
| Bağımlılık kurulumu | | |
| Testler | | |
| İmaj build (önbellekli) | | |
| İmaj build (önbelleksiz) | | |
| Registry push | | |
| **Toplam** | | |

Şimdi asıl soruyu yanıtlayın: **Bu adımları günde kaç kez yapıyorsunuz ve
kaç kez birini atlıyorsunuz?**

Temizlik:

```bash
docker rmi ctech-api:olcum "$IMAJ:olcum" 2>/dev/null
```

#### 2. Fail fast sırasını kurun (8 dk)

Beş adımı iki ölçüte göre sıralayın:

| Adım | Süre | Ne kadar bilgi verir |
|---|---|---|
| Bağımlılık kurulumu | | Az: sadece kurulum bozuk mu |
| Testler | | Çok: iş kuralları çalışıyor mu |
| İmaj build | | Orta: paketlenebiliyor mu |
| Registry push | | Az: erişim var mı |

**Fail fast kuralı:** kısa süren ve çok bilgi veren kontrol en başa gelir.

Sıralamanızı yazın ve gerekçelendirin:

```
1. ______________  cunku ______________
2. ______________  cunku ______________
3. ______________  cunku ______________
4. ______________  cunku ______________
```

Tartışın: imaj build testlerden önce mi sonra mı olmalı?
Paralel çalıştırılabilir mi? Hangi durumda hangisi doğru?

#### 3. Pipeline planını yazın (10 dk)

Şimdi aşamaları tanımlayın. Depo kökünde `PIPELINE-PLANI.md` oluşturun:

```markdown
# Pipeline planı

## Aşamalar

| Aşama | Job | Ne yapar | Girdi | Çıktı | Süre hedefi |
|---|---|---|---|---|---|
| kur | | | | | |
| test | | | | | |
| build | | | | | |
| yayinla | | | | | |

## Tetikleyiciler

| Olay | Hangi aşamalar çalışır |
|---|---|
| Özellik dalına push | |
| Merge request | |
| main dalına merge | |
| Etiket (tag) push | |

## Aşamalar arası veri taşıma

| Ne taşınacak | Nereden nereye | Nasıl |
|---|---|---|
| node_modules | kur → test | artifact / cache |
| test raporu | test → arayüz | artifact report |
| imaj | build → registry | push |

## Başarısızlıkta ne olur

| Aşama düşerse | Sonraki aşamalar | Kim haberdar olur |
|---|---|---|
| test | | |
| build | | |
```

Tabloları doldurun. Lab 3'te bu planı `.gitlab-ci.yml` haline getireceksiniz.

```bash
git add PIPELINE-PLANI.md
git commit -m "docs: pipeline plani"
git push
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-04/dogrula.sh 1
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `time` çıktısı görünmüyor | Alt kabukta çalıştı | `time (komut)` biçimini kullanın |
| `npm ci` çok uzun sürüyor | node_modules yok, sıfırdan | Normaldir; ölçtüğünüz şey budur |
| `docker push` "denied" | Yanlış proje yolu | `<KATILIMCI>` yerine kullanıcı adınızı yazın |
| Build önbellekli ve önbelleksiz aynı sürede | Katman sırası yanlış | Gün 2 Lab 3 adım 3'e dönün |

### Bitirdiyseniz

- Ölçtüğünüz toplam süreyi günlük değişiklik sayısıyla çarpın. Ekip haftada
  kaç saat bu işe harcıyor?
- Gün 1'deki değer akışı haritanızı açın. Bu beş adım haritanın neresinde?
  Bekleme süresi mi işlem süresi mi?
- GitLab CI, Jenkins ve GitHub Actions'ı üç ölçütle karşılaştırın:
  runner mimarisi, pipeline tanımının nerede durduğu, kurumsal ortamda
  self-hosted kurulum yükü. Kendi kurumunuz için hangisi uygun?
