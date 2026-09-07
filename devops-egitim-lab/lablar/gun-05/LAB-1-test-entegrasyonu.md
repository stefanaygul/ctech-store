# Gün 5 · Modül 1 — Test stratejisi ve pipeline entegrasyonu
## Lab: Testlerin pipeline'a eklenmesi ve coverage raporunun üretilmesi

**Süre:** 35 dk · **Ön koşul:** Gün 4 Lab 3

### Modülden hatırlayın

- Test piramidi: çok sayıda hızlı unit test, daha az integration test,
  çok az end-to-end test. Yukarı çıktıkça maliyet artar, geri bildirim yavaşlar.
- Hangi test hangi aşamada: merge request'te hızlı testler, merge sonrası
  ağır testler, gece koşan uzun senaryolar.
- Coverage bir **kapsam** ölçüsüdür, kalite ölçüsü değildir. Yüzde 100 coverage
  hatasız kod demek değildir; yüzde 0 coverage ise hiçbir şey doğrulanmıyor demektir.
- Test raporları pipeline'da yayınlanmalı ve merge request üzerinde görünür olmalı;
  aksi halde kimse okumaz.

### Ne yapacaksınız

Testler zaten pipeline'da çalışıyor ama sonuçlarını kimse okumuyor.
Bu labda raporu ve coverage'ı görünür hale getirecek, sonra **bilerek bir
testi kırıp** pipeline'ın nasıl davrandığını göreceksiniz.

Kırmızı bir pipeline'ın ne zaman iyi haber olduğunu anlamak bu labın amacıdır.

### Başlamadan önce

```bash
cd ~/ctech-store && git pull
cd api && npm test 2>&1 | tail -4
```

Beklenen çıktı:

```
Test Suites: 3 passed, 3 total
Tests:       15 passed, 15 total
```

### Adımlar

#### 1. Test piramidini bu uygulamada bulun (5 dk)

```bash
cd ~/ctech-store/api
ls test/
npm run coverage 2>&1 | sed -n '/File/,/^$/p' | head -18
```

Gerçek çıktı (özet):

```
File             | % Stmts | % Branch | % Funcs | % Lines |
-----------------|---------|----------|---------|---------|
All files        |   38.27 |    28.29 |   35.71 |   39.27 |
 src/domain      |     100 |     100  |    100  |    100  |
  pricing.js     |     100 |     100  |    100  |    100  |
 src/routes      |   25.85 |     4.8  |  29.41  |     26  |
  orders.js      |   12.35 |       0  |      0  |  12.64  |
  products.js    |   19.04 |       0  |      0  |  19.35  |
```

Bu tablo test piramidini gösteriyor. Tabloya yazın:

| Katman | Coverage | Neden bu seviyede |
|---|---|---|
| `src/domain` (saf iş kuralları) | | |
| `src/routes` (HTTP + veri tabanı) | | |

Saf fonksiyonları test etmek kolaydır. Veri tabanına bağlanan uç noktaları
test etmek gerçek bağımlılık ya da mock gerektirir; maliyeti yüksektir.

Bu, "coverage neden yüzde 39" sorusunun cevabıdır. Sayı düşük değil,
**dengesiz**.

#### 2. Coverage rozetini pipeline'a ekleyin (5 dk)

`.gitlab-ci.yml` içinde `test:birim` job'una ekleyin:

```yaml
  coverage: '/All files\s*\|\s*([\d.]+)/'
```

Bu düzenli ifade jest çıktısındaki "All files" satırından yüzdeyi çıkarır.

#### 3. Raporları her durumda toplayın (5 dk)

Aynı job'un `artifacts` bloğunu genişletin:

```yaml
  artifacts:
    when: always
    expire_in: 1 week
    paths:
      - api/coverage/
      - api/reports/
    reports:
      junit: api/reports/junit.xml
```

`when: always` kritiktir: test **başarısız olsa da** rapor yüklensin.
Aksi halde hata durumunda elinizde hiçbir şey kalmaz.

```bash
cd ~/ctech-store
git add .gitlab-ci.yml
git commit -m "ci: coverage rozeti ve test raporu"
git push
```

Pipeline sayfasında **Tests** sekmesini açın: 15 testin listesi süreleriyle.
Job kartında coverage yüzdesi.

#### 4. Bir testi bilerek kırın (10 dk)

`api/src/domain/pricing.js` içinde KDV oranını değiştirin:

```js
const VAT_RATE = 0.18;   // onceki deger: 0.20
```

Yerelde çalıştırın:

```bash
cd api && npm test
```

Gerçek çıktı:

```
FAIL test/pricing.test.js
  ● calculateVat › KDV oranini uygular

    expect(received).toBe(expected)

    Expected: 20
    Received: 18

       8 |   test('KDV oranini uygular', () => {
    >  9 |     expect(calculateVat(100)).toBe(20);
         |                               ^

Test Suites: 1 failed, 2 passed, 3 total
Tests:       4 failed, 11 passed, 15 total
```

Tek bir sabitin değişmesi **dört testi** birden düşürdü. Testler birbirine
zincirlenmiş değil; aynı iş kuralına bağlı oldukları için birlikte düştüler.

Pipeline'a gönderin:

```bash
cd ~/ctech-store
git checkout -b deneme/kdv-degisikligi
git commit -am "fix(pricing): kdv orani 18'e cekildi"
git push -u origin deneme/kdv-degisikligi
```

Pipeline'ı izleyin. `test:birim` kırmızı olmalı ve **build job'ları
çalışmamalı**.

**Tests** sekmesine bakın: dört başarısız testin adı ve beklenen/alınan
değerler orada. Log'a girmenize gerek yok.

#### 5. Doğru davranışı tartışın (5 dk)

Bu pipeline **başarılı** çalıştı. Kırmızı olması hatası değil, işini yapmasıdır.

Üç soru:

1. KDV oranı gerçekten 18 olacaksa ne yapılmalı?
2. Test güncellenmeden bu değişiklik üretime gitseydi ne olurdu?
3. Testi silmek bir çözüm mü? Neden değil?

Cevaplar: is kuralı değiştiyse test de güncellenir. Testi silmek, kuralı
kimsenin doğrulamadığı anlamına gelir.

#### 6. Geri alın (5 dk)

```bash
git checkout main
git branch -D deneme/kdv-degisikligi
git push origin --delete deneme/kdv-degisikligi
git log --oneline -1
```

`main` dalındaki pipeline'ın hâlâ yeşil olduğunu doğrulayın.

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-05/dogrula.sh 1
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| Coverage rozeti görünmüyor | Düzenli ifade eşleşmedi | Satırı tırnak içinde ve tam kopyalayın |
| Tests sekmesi boş | junit dosyası üretilmedi | `api/reports/junit.xml` yolunu kontrol edin |
| Test başarısızken artifact yok | `when: always` eksik | Ekleyin |
| `build:api` kırmızı teste rağmen çalıştı | Job'da `needs: []` var | Bu job'u stage sırasından çıkarır; bilinçli mi kontrol edin |
| Yerel test geçiyor, pipeline'da düşüyor | Node sürümü farklı | Gün 4 vaka 3'e bakın |
| `git push origin --delete` reddedildi | Dal korumalı | GitLab arayüzünden silin |

### Bitirdiyseniz

- `orders.js` için bir test yazmayı **denemeyin**; onun yerine neden zor
  olduğunu yazın. Hangi bağımlılıklar test edilebilirliği engelliyor?
- Testcontainers yaklaşımını araştırın: gerçek bir Postgres container'ı
  başlatıp integration test yazmak. Bu uygulamada hangi testler bundan
  faydalanırdı?
- `jest --coverage --coverageThreshold '{"global":{"lines":50}}'` çalıştırın.
  Çıkış kodu ne oldu? Bu, kalite kapısının en basit hâlidir.
- `test:birim` job'una `allow_failure: true` ekleyip itin. Pipeline yeşil
  ama test kırmızı. Bu ne zaman doğru bir tercih, ne zaman tehlikelidir?
