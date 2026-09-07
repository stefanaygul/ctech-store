# Gün 10 · Modül 2 — Log ile sorun giderme
## Lab: Enjekte edilen hatanın correlation ID ile kök nedeni

**Süre:** 45 dk · **Ön koşul:** Modül 1 labı (Loki ve Promtail çalışıyor)

### Modülden hatırlayın

- Sorun giderme **ölçmekle** başlar, tahminle değil. "Herhalde veri tabanı" bir kanıt değildir.
- **Correlation ID** bir isteğin bıraktığı izdir. Bileşenler arasında taşınırsa, dağınık logları tek bir hikâyeye bağlar.
- Bir bileşeni "sağlıklı" ilan etmeden önce bunu gösteren bir çıktı almak gerekir.
- Hata mesajları çoğu zaman **yanıltır**: `error: "timeout"` hangi bağımlılığın zaman aşımına düştüğünü söylemez.
- Bugün elinizde yalnızca **log** var. Metrikler Modül 3'te gelecek. Bu bilerek böyle: log'la ne kadar ileri gidilebildiğini görmeniz gerekiyor.

### Ne yapacaksınız

Bu bir lab değil, bir **nöbet vakası**. Size bir destek kaydı verilecek.
Kök nedeni bulacak ve bir sayfalık bulgu yazacaksınız.

### Başlamadan önce

Eğitmen arızayı enjekte eder:

```bash
~/lab/senaryolar/olay-senaryosu/baslat.sh
```

Betik arka planda müşteri trafiği de başlatır; belirtiyi üretecek yük odur.

### Destek kaydı CTECH-3391

**Başlık:** Ürün listesi ara sıra hata veriyor
**Önem:** Yüksek
**Bildiren:** Müşteri hizmetleri

> Müşteriler mağaza sayfasını açtığında bazen "bir şeyler ters gitti" hatası
> alıyor. Sayfayı yenileyince genelde düzeliyor. Sipariş oluşturma çalışıyor,
> ödeme çalışıyor. Dün akşamdan beri böyle. Ne değiştiğini bilmiyoruz.

### Kurallar

- Önce **ölçün**, sonra tahmin edin.
- Bir bileşeni "sağlıklı" ilan etmeden önce bunu gösteren bir çıktı alın.
- `senaryolar/olay-senaryosu/cozum.md` dosyasına **bakmayın**.
- 45 dakikanız var. 30. dakikada kök nedeni bulamadıysanız eğitmenden ipucu isteyin.

### Beklenen çıktı

`OLAY-CTECH-3391.md` dosyası. Beş başlık:

1. **Belirti** — kullanıcının gördüğü şey, sayılarla
2. **Etki** — isteklerin yüzde kaçı, hangi uç nokta, ne zamandan beri
3. **Kök neden** — tek cümle. "X yavaş" yetmez; hangi bileşenin hangi davranışı
4. **Kanıt** — kök nedeni gösteren log satırı. Kopyalayın
5. **Kalıcı çözüm önerisi** — kodda ya da yapılandırmada ne değişmeli

### Yol gösterici adımlar

Takıldığınızda bu sırayı izleyin. Her adımda **ne gördüğünüzü yazın**.

#### 1. Önce belirtiyi doğrulayın

Şikâyet "bazen" diyor. Kaç isteğin kaçı?

```bash
HATA=0; TOPLAM=0
for i in $(seq 1 30); do
  KOD=$(curl -s -o /dev/null -w '%{http_code}' --max-time 8 http://localhost:30080/api/products)
  TOPLAM=$((TOPLAM+1)); [ "$KOD" = "500" ] && HATA=$((HATA+1))
done
echo "$HATA/$TOPLAM istek 500 dondu"
```

Bir sayı elde ettiniz. Artık "bazen" değil, ölçülmüş bir oran var.

#### 2. Etkilenen uç noktayı daraltın

Sipariş ve ödeme çalışıyor deniyor. Doğrulayın:

```bash
for u in /api/products /api/version /health /ready; do
  printf '%-16s ' "$u"
  curl -s -o /dev/null -w '%{http_code}\n' --max-time 8 "http://localhost:30080$u"
done
```

#### 3. Süreye bakın

Başarılı istekler de yavaş mı, yoksa yalnızca başarısızlar mı?

```bash
for i in $(seq 1 10); do
  curl -s -o /dev/null -w '%{http_code} %{time_total}s\n' --max-time 10 http://localhost:30080/api/products
done
```

Bu çıktıdaki desen önemli bir ipucudur.

#### 4. Bağımlılıkları eleyin

```bash
kubectl -n ctech get pods
kubectl -n ctech exec deploy/ctech-postgres -- psql -U ctech -d ctech -c 'select count(*) from products'
kubectl -n ctech exec deploy/ctech-redis -- redis-cli ping
kubectl -n ctech run r --rm -i --restart=Never --image=curlimages/curl:8.11.1 --labels='app=web' -- \
  curl -s http://ctech-api:3000/ready
```

Her birini "sağlıklı" ilan etmeden önce çıktısını kaydedin.

#### 5. Bir correlation ID yakalayın

Hata dönen bir isteğin kimliğini alın:

```bash
curl -s --max-time 10 http://localhost:30080/api/products | python3 -c "
import sys,json
try: print(json.load(sys.stdin).get('correlationId','(hata donmedi, tekrar deneyin)'))
except Exception: print('(hata donmedi, tekrar deneyin)')"
```

#### 6. İzi sürün

```bash
~/ctech-store/araclar/olay-log-ara.sh <correlation-id>
```

ya da doğrudan Loki üzerinden:

```bash
kubectl -n izleme port-forward svc/loki 3100:3100 &
curl -s -G "http://localhost:3100/loki/api/v1/query_range" \
  --data-urlencode 'query={namespace="ctech"} |= "<correlation-id>"' \
  --data-urlencode "limit=50" | python3 -c "
import sys,json
for s in json.load(sys.stdin)['data']['result']:
    for ts, line in s['values']:
        print(line[:200])"
```

Bu isteğin bıraktığı **bütün** satırları zaman sırasıyla göreceksiniz.
Hangi satırlar arasında zaman kaybı var?

#### 7. Hata mesajını sorgulayın

Uygulamanın kendi hata satırını bulun:

```bash
curl -s -G "http://localhost:3100/loki/api/v1/query_range" \
  --data-urlencode 'query={namespace="ctech",app="api",level="error"}' \
  --data-urlencode "limit=5" | python3 -c "
import sys,json
for s in json.load(sys.stdin)['data']['result']:
    for ts, line in s['values'][:3]:
        print(line[:220])"
```

Muhtemelen şuna benzer:

```json
{"level":"error","component":"products","correlation_id":"...",
 "message":"failed to list products","error":"timeout"}
```

**Bu satır size kök nedeni söylemiyor.** `timeout` hangi bağımlılığın?
Bu, gerçek olayların çoğunda karşılaşacağınız durumdur: hata mesajı
sorunun *sonucunu* anlatır, *sebebini* değil.

Buradan nasıl devam edersiniz? İki yol var:

- **Kod okumak:** `api/src/routes/products.js` içinde hangi çağrılar var?
  Hangisi `timeout` fırlatabilir?
- **Log'da başka bileşen aramak:** aynı correlation ID'nin başka
  `component` değerleriyle satırları var mı?

```bash
curl -s -G "http://localhost:3100/loki/api/v1/query_range" \
  --data-urlencode 'query={namespace="ctech",app="api"} |= "<correlation-id>"' \
  --data-urlencode "limit=50" | python3 -c "
import sys,json,collections
c=collections.Counter()
for s in json.load(sys.stdin)['data']['result']:
    for ts,line in s['values']:
        try: c[json.loads(line).get('component')] += 1
        except Exception: pass
print(c)"
```

#### 8. Bulgunuzu yazın

`OLAY-CTECH-3391.md` dosyasını beş başlıkla doldurun. Kanıt bölümüne
gerçek log satırını yapıştırın.

#### 9. Grupça tartışın

Eğitmen çözümü açıklamadan önce şu soruları konuşun:

1. Kaç dakikada kök nedene ulaştınız? Nerede zaman kaybettiniz?
2. Hata mesajı `error: "timeout"` yerine ne yazsaydı doğrudan doğru yere giderdiniz?
3. Bu olay üretimde olsaydı, sizi kim uyarırdı? (Bugün: müşteri hizmetleri.)
4. Elinizde metrik olsaydı hangi adımları atlayabilirdiniz?

Üçüncü soru Modül 4'ün, dördüncü soru Modül 3'ün konusudur.

#### 10. Ortamı toparlayın

```bash
~/lab/senaryolar/olay-senaryosu/durdur.sh
```

```bash
cd ~/ctech-store
git add OLAY-CTECH-3391.md
git commit -m "docs(olay): CTECH-3391 kok neden analizi"
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-10/dogrula.sh 2
```

Şunlara cevap verebilmelisiniz:

1. Belirtiyi bir sayıya çevirdiniz. Bu neden ilk adım olmalı?
2. `error: "timeout"` mesajı sizi hangi yanlış yöne götürdü?
3. Correlation ID olmasaydı bu izi nasıl sürerdiniz?
4. Redis'i "sağlıklı" ilan ederken hangi çıktıya dayandınız? `redis-cli ping` yeterli mi?
5. Bu olay bir daha olmadan önce yakalanabilir miydi? Nasıl?

### Takılırsanız

Eğitmenden isteyebileceğiniz kademeli ipuçları:

| Sıra | İpucu |
|---|---|
| 1 | Hata her istekte değil, bir oranda geliyor. Bu neyi eler? |
| 2 | Başarısız isteklerin süresine bakın. Ne kadar sürüyorlar? |
| 3 | O süre size tanıdık bir sayıyı hatırlatıyor mu? ConfigMap'e bakın. |
| 4 | `api/src/routes/products.js` içinde postgres dışında hangi çağrı var? |
| 5 | ConfigMap'te `CHAOS_` ile başlayan bir anahtar var mı? |

Beşinci ipucu cevabı verir; oraya kadar gelmeden vermeyin.

### Bitirdiyseniz

Bir sonraki labda metrik altyapısını kuracak ve bu olayı bu sefer tek
sorguyla göreceksiniz.

Erken bitirdiyseniz: `api/src/routes/products.js` içindeki hata yakalamayı
düzeltin — cache hatası genel bir 500'e dönüşmesin, cache atlanıp veri
tabanından okunsun. Bu, olayın **kalıcı çözümüdür**: cache bir hızlandırma
katmanıdır, düştüğünde servis düşmemelidir.
