# Gün 10 · Modül 4 — Dashboard, alerting ve kapanış
## Lab: Dashboard, alarm kuralı ve bilinçli hata ile tetikleme

**Süre:** 40 dk · **Ön koşul:** Modül 3 labı (Prometheus metrik topluyor)

### Modülden hatırlayın

- **Dashboard soru sormak içindir, süslemek için değil.** İlk ekranda yalnızca "sistem sağlıklı mı" sorusunun cevabı olmalı.
- **Alarm insan uyandırır.** Uyanan kişinin yapabileceği bir şey yoksa o alarm yanlıştır.
- **`for:` süresi gürültüyü keser.** Anlık bir sıçrama alarm değildir.
- **SLI** ölçülen şeydir, **SLO** hedeftir, **error budget** hedefin izin verdiği hata payıdır.
- **Alert fatigue** en büyük tehlikedir: sürekli çalan alarm, çalmayan alarmdan kötüdür çünkü insanlar bakmayı bırakır.

### Ne yapacaksınız

Grafana'yı kuracak, dashboard'u açacak, alarm kurallarını inceleyecek ve
**gerçekten bir alarm tetikleyeceksiniz**. Sonra SLO ve error budget
hesaplayıp eğitimi kapatacaksınız.

### Başlamadan önce

```bash
kubectl -n izleme get pods
curl -s http://localhost:9090/api/v1/targets?state=active | grep -c '"health":"up"'
```

### Adımlar

#### 1. Grafana'yı kurun

`izleme/30-grafana-config.yaml` — veri kaynaklarını ve dashboard'u
**provisioning** ile tanımlayın. Elle tıklayarak kurulan Grafana, pod
silindiğinde yok olur.

```yaml
  datasources.yaml: |
    apiVersion: 1
    datasources:
      - name: Prometheus
        type: prometheus
        url: http://prometheus:9090
        isDefault: true
      - name: Loki
        type: loki
        url: http://loki:3100
```

`izleme/31-grafana.yaml` — Deployment ve NodePort Service.

```bash
kubectl apply -f izleme/
kubectl -n izleme rollout status deploy/grafana
```

`http://<makinenizin-ip>:30300` — kullanıcı `admin`, parola ConfigMap'te.

#### 2. Veri kaynaklarının hazır geldiğini görün

**Connections > Data sources** altında iki kaynak olmalı ve ikisi de
"Test" düğmesine yeşil dönmeli. Elle eklemediniz; provisioning yaptı.

Bu, Gün 6'da öğrendiğiniz aynı ilkenin bir başka uygulamasıdır: **tıklanan
şey kaybolur, yazılan şey kalır.**

#### 3. Dashboard'u açın

**Dashboards > Ctech Store**. Dört panel:

| Panel | Sorgu | Hangi soruya cevap verir |
|---|---|---|
| İstek hızı | `sum(rate(ctech_http_requests_total[5m]))` | Trafik var mı |
| Hata oranı | `sum(rate(ctech_http_requests_total{status=~"5.."}[5m])) / sum(rate(ctech_http_requests_total[5m]))` | Kullanıcı hata alıyor mu |
| p95 gecikme | `histogram_quantile(0.95, sum(rate(ctech_http_request_duration_seconds_bucket[5m])) by (le))` | Yavaş mı |
| Pod sayısı | `count(up{job="ctech-pods"} == 1)` | Kaç örnek ayakta |

**Dört panel yeterli mi?** Bu tartışmalıdır. Kural şudur: ilk ekran
"sistem sağlıklı mı" sorusuna 5 saniyede cevap vermeli. Ayrıntı ikinci
ekranda durur.

Kırk panelli bir dashboard, hiç dashboard olmamasıyla neredeyse aynıdır.

#### 4. Alarm kurallarını inceleyin

`izleme/11-prometheus-config.yaml` içindeki kurallara bakın:

```bash
curl -s http://localhost:9090/api/v1/rules | python3 -c "
import sys,json
for g in json.load(sys.stdin)['data']['groups']:
    for r in g['rules']:
        print(f\"  {r['name']:<20} for={r.get('duration','?')}s  {r.get('state')}\")"
```

Her kuralda üç parça vardır:

| Parça | Ne yapar |
|---|---|
| `expr` | Koşul |
| `for` | Koşulun ne kadar süre doğru kalması gerektiği |
| `annotations` | Uyanan kişiye **ne yapacağını** söyleyen metin |

`for: 2m` neden var? Anlık bir sıçrama alarm değildir. Bu satır olmadan
her geçici dalgalanma birini uyandırır — ve iki hafta içinde kimse
alarmlara bakmaz.

**`annotations` alanını okuyun.** İyi bir alarm mesajı şunları içerir:
ne oldu, ne kadar süredir, etkisi ne, ilk bakılacak yer neresi.
"YuksekHataOrani firing" mesajı gece 03:00'te işe yaramaz.

#### 5. Alertmanager'ı kurun

`izleme/20-alertmanager.yaml` ve `izleme/21-alarm-alici.yaml`.

`alarm-alici` gerçek bir bildirim kanalı yerine gelen webhook'ları loglayan
küçük bir servistir. Üretimde burası Slack, PagerDuty ya da e-posta olur.

```bash
kubectl apply -f izleme/
kubectl -n izleme rollout status deploy/alertmanager
```

#### 6. Alarmı gerçekten tetikleyin

Kural yazmak yetmez; **çaldığını görmek** gerekir. Yazılıp hiç test edilmemiş
alarm, olmayan alarmdır.

```bash
~/lab/senaryolar/olay-senaryosu/baslat.sh
```

Prometheus'u izleyin — kural önce `pending` (koşul doğru ama `for` süresi
dolmadı), sonra `firing` olur:

```bash
watch -n 10 'curl -s http://localhost:9090/api/v1/rules | python3 -c "
import sys,json
for g in json.load(sys.stdin)[\"data\"][\"groups\"]:
    for r in g[\"rules\"]:
        print(r[\"name\"], r[\"state\"])"'
```

Alarm çaldığında bildirimi görün:

```bash
kubectl -n izleme logs -l app=alarm-alici --tail=20
```

Grafana'da da görünür: **Alerting > Alert rules**.

#### 7. Arızayı durdurun ve alarmın kapandığını görün

```bash
~/lab/senaryolar/olay-senaryosu/durdur.sh
```

Alarmın `resolved` bildirimini gönderdiğini doğrulayın:

```bash
kubectl -n izleme logs -l app=alarm-alici --tail=10 | grep -i resolved
```

**Kapanma bildirimi de önemlidir.** Kapandığını söylemeyen bir alarm
sistemi, insanları manuel doğrulamaya zorlar.

#### 8. SLI, SLO ve error budget hesaplayın

Şimdiye kadar "hata oranı yüksek" dediniz. **Ne kadar yüksek fazla?**
Bu sorunun cevabı bir mühendislik kararıdır, bir eşik değil.

`izleme/SLO-NOTU.md` dosyasını **siz** doldurun:

**SLI (Service Level Indicator)** — ölçtüğünüz şey:

```
basarili_istek_orani = 
  sum(rate(ctech_http_requests_total{status!~"5.."}[30d]))
  / sum(rate(ctech_http_requests_total[30d]))
```

**SLO (Service Level Objective)** — hedefiniz. Örnek: **%99,5**.

**Error budget** — SLO'nun izin verdiği hata payı:

| SLO | 30 günde izin verilen kesinti |
|---|---|
| %99 | 7 saat 12 dakika |
| %99,5 | 3 saat 36 dakika |
| %99,9 | 43 dakika |
| %99,99 | 4 dakika 19 saniye |

Bugünkü olayınızın bütçenizden ne kadarını yediğini hesaplayın:

```bash
curl -s -G 'http://localhost:9090/api/v1/query' \
  --data-urlencode 'query=1 - (sum(rate(ctech_http_requests_total{status!~"5.."}[1h])) / sum(rate(ctech_http_requests_total[1h])))' \
  | python3 -c "
import sys,json
r = json.load(sys.stdin)['data']['result']
oran = float(r[0]['value'][1]) if r else 0
print(f'son 1 saatteki hata orani: %{oran*100:.2f}')
butce = 0.005     # %99.5 SLO
print(f'30 gunluk butce: %{butce*100:.2f} = {butce*30*24*60:.0f} dakika')
print(f'bu hizda butce {butce/oran if oran else float(\"inf\"):.1f} saatte biter')"
```

**Error budget neden değerlidir:** "Ne zaman özellik geliştirmeyi bırakıp
güvenilirliğe dönmeliyiz" sorusuna sayısal cevap verir. Bütçe bittiyse
yeni özellik durur, güvenilirlik işi başlar. Bu, tartışmayı fikirden
veriye taşır.

**Çalışma kâğıdına yazın:** Ctech Store için hangi SLO'yu seçerdiniz?
%99,99 neden kötü bir varsayılan olabilir?

#### 9. Alert fatigue'i konuşun

Şu an dört alarmınız var. Elli olsaydı ne olurdu?

Kendi kurallarınızı şu üç soruyla değerlendirin:

| Soru | `YuksekHataOrani` | `YavasYanit` | `CacheZamanAsimi` | `ApiKapali` |
|---|---|---|---|---|
| Çaldığında insan bir şey yapabilir mi? | | | | |
| Gece 03:00'te uyandırmaya değer mi? | | | | |
| Kullanıcı bunu hissediyor mu? | | | | |

Üçüne de "hayır" diyorsanız o alarm **silinmeli** ya da bir dashboard
paneline dönüştürülmelidir.

Yaygın bir ayrım:

| Tür | Ne zaman | Nereye gider |
|---|---|---|
| **Page** (uyandırır) | Kullanıcı etkileniyor ve müdahale gerekiyor | Telefon, PagerDuty |
| **Ticket** (bekler) | Önemli ama mesai saatinde bakılabilir | Jira, e-posta |
| **Dashboard** (bilgi) | İzlenir ama bildirim üretmez | Grafana |

Dört alarmınızı bu üç kategoriye dağıtın ve `SLO-NOTU.md` içine yazın.

#### 10. Ne kurmadınız

Dürüst olmak, tam olmaktan daha faydalıdır. Bugün kurmadıklarınız:

| Eksik | Neyi çözerdi | Ne zaman gerekir |
|---|---|---|
| **Distributed tracing** | "Bu istek nerede zaman kaybetti" sorusuna doğrudan cevap | Servis sayısı arttığında (10+) |
| **Exporter'lar** | Postgres/Redis iç metrikleri | Veri tabanı sorunları sıklaştığında |
| **Log tabanlı alarm** | Metrik olmayan olaylar için | Belirli hata desenlerini yakalamak için |
| **Sentetik izleme** | Kullanıcı gelmeden önce arızayı görmek | Trafiğin düşük olduğu saatlerde |
| **Chaos engineering** | Varsayımlarınızı doğrulamak | Sistem "sağlam" sayılmaya başladığında |

Son satırı bugün biraz yaptınız: olay senaryosu kontrollü bir arıza
enjeksiyonuydu. Farkı, düzenli ve planlı yapmaktır — **game day**.

#### 11. Postmortem yazın

Modül 2'deki olay için bir postmortem yazın. `POSTMORTEM-CTECH-3391.md`:

```markdown
# Postmortem: CTECH-3391

## Özet
Bir cümle: ne oldu, kimi etkiledi, ne kadar sürdü.

## Zaman çizelgesi
| Saat | Ne oldu |
|---|---|
| ... | Arıza başladı |
| ... | Müşteri hizmetleri bildirdi |
| ... | Kök neden bulundu |
| ... | Çözüldü |

## Etki
Kaç istek, hangi oranda, error budget'ın yüzde kaçı.

## Kök neden
Tek cümle.

## Ne iyi gitti
## Ne kötü gitti
## Şanslıydık
## Aksiyonlar
| Aksiyon | Sahip | Tarih |
|---|---|---|
```

**Kural: postmortem suçlamaz (blameless).** "X yanlış yapılandırdı" değil,
"yanlış yapılandırmanın fark edilmesini sağlayacak bir kontrol yoktu"
yazılır. Amaç kişiyi değil sistemi düzeltmektir.

En önemli iki başlık **"Şanslıydık"** ve **"Aksiyonlar"**dır. İlki daha
kötüsünün neden olmadığını sorar; ikincisi sahipsiz ve tarihsiz kalırsa
postmortem bir yazı alıştırmasına dönüşür.

Bugünkü olayda: müşteri hizmetleri bildirmeseydi ne kadar sürerdi?
Aksiyon listenizin ilk maddesi muhtemelen budur.

#### 12. Gün 1'deki kâğıdı tekrar açın

Gün 1 Modül 1'de değer akışı haritası çizmiş, "bir satır kod değişikliği
üretime kaç günde çıkıyor" sorusunu cevaplamıştınız.

Aynı soruyu şimdi cevaplayın:

| | Gün 1 | Gün 10 |
|---|---|---|
| Bir satır değişiklik üretime kaç adımda çıkar | | |
| Kaç adım elle yapılıyor | | |
| Bir hata ne kadar sürede fark edilir | | |
| Geri alma ne kadar sürer | | |
| Üretimde ne çalıştığını nereden bilirsiniz | | |

Son satırın cevabı Gün 1'de "sunucuya bakarız", Gün 10'da "konfigürasyon
deposunun git geçmişi"dir. On günün özeti budur.

#### 13. Commit edin

```bash
cd ~/ctech-store
git add izleme/ POSTMORTEM-CTECH-3391.md
git commit -m "feat(izleme): grafana, alarm kurallari, SLO notu ve postmortem"
git push origin main
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-10/dogrula.sh
```

Bu son doğrulama on günün tamamını kontrol eder.

Şunlara cevap verebilmelisiniz:

1. `for: 2m` olmasaydı ne olurdu?
2. Bir alarmın "iyi" olduğunu nasıl anlarsınız?
3. %99,9 SLO'nun 30 günlük error budget'ı kaç dakikadır?
4. Error budget bittiğinde ekip ne yapmalı?
5. Postmortem'in "şanslıydık" başlığı neden var?
6. Grafana'yı elle yapılandırsaydınız hangi ilkeyi çiğnemiş olurdunuz?

### Takılırsanız

| Belirti | Sebep |
|---|---|
| Grafana'da veri kaynağı yok | ConfigMap doğru yola mount edilmemiş |
| Panel boş | Zaman aralığı çok dar ya da metrik adı yanlış |
| Alarm `pending`de takılı | `for` süresi henüz dolmadı; bekleyin |
| Alarm çalmıyor | Koşul hiç sağlanmıyor; `expr`i Prometheus'ta elle çalıştırın |
| Alertmanager bildirim göndermiyor | `alerting` bloğu Prometheus config'inde tanımlı değil |
| `resolved` bildirimi gelmiyor | Alertmanager `send_resolved: true` istiyor |

### Bitirdiyseniz — eğitim sonu

**Gün sonu çıktısı:** Uygulamanın logları toplanıyor, metrikleri izleniyor
ve anomali durumunda uyarı üretiliyor.

**On günün çıktısı:** Kod, pipeline, kalite kapısı, dağıtım, cluster,
paketleme, GitOps, güvenlik ve gözlemlenebilirlik — hepsi birbirine bağlı,
hepsi versiyonlanmış, hepsi tekrarlanabilir.

Buradan sonrası için üç öneri:

1. **Kendi sisteminizde bir değer akışı haritası çizin.** Gün 1'deki
   alıştırmayı kendi işinizle yapın; en büyük darboğaz muhtemelen
   beklediğiniz yerde değildir.
2. **Bir tane şey seçin ve yapın.** On günü birden uygulamaya çalışmak
   yerine, en çok acıtan tek şeyi otomatikleştirin.
3. **Kırın ve izleyin.** Bir game day planlayın: kontrollü bir arıza
   enjekte edin ve ekibin ne kadar sürede fark ettiğini ölçün.

Erken bitirdiyseniz: Loki'yi Grafana'da Explore ile açın ve
`sum by (level) (count_over_time({namespace="ctech"}[5m]))` sorgusunu
çalıştırın. Log'dan üretilmiş bir metriği bir dashboard paneline ekleyin —
metrik ve log ayaklarının aynı ekranda buluştuğu yer burasıdır.
