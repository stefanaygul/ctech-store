# Gün 10 — Logging, Monitoring ve Alerting

**Müfredat amacı:** Kurduğunuz sistemin ne yaptığını **görebilir** hale
gelmek. Dokuz gün boyunca inşa ettiniz; bugün gözlemliyorsunuz.

**Gün sonu çıktısı:** Uygulamanın logları toplanıyor, metrikleri izleniyor
ve anomali durumunda uyarı üretiliyor.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Observability ve logging | [Log toplama ve sorgulama](LAB-1-log-toplama.md) | 40 dk |
| 2 · Log ile sorun giderme | [Olay senaryosu: CTECH-3391](LAB-2-olay-senaryosu.md) | 45 dk |
| 3 · Metrikler ve Prometheus | [Metrik toplama ve RED](LAB-3-prometheus.md) | 40 dk |
| 4 · Dashboard, alerting ve kapanış | [Dashboard, alarm, SLO, postmortem](LAB-4-dashboard-ve-alarm.md) | 40 dk |

Toplam lab süresi: 165 dk.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 09:55 | Modül 1 anlatım |
| 09:55 - 10:35 | Lab 1 |
| 10:35 - 10:45 | Ara |
| 10:45 - 11:10 | Modül 2 anlatım (kısa; asıl iş labda) |
| 11:10 - 11:55 | Lab 2 — olay senaryosu |
| 11:55 - 12:15 | Olay tartışması, eğitmen çözümü |
| 12:15 - 13:05 | Öğle |
| 13:05 - 13:40 | Modül 3 anlatım |
| 13:40 - 14:20 | Lab 3 |
| 14:20 - 14:30 | Ara |
| 14:30 - 15:05 | Modül 4 anlatım |
| 15:05 - 15:45 | Lab 4 |
| 15:45 - 16:15 | Kapanış: Gün 1 kâğıdı, `dogrula.sh`, değerlendirme |

## Modül sırası neden böyle

Olay senaryosu (Modül 2) **bilerek** Prometheus'tan (Modül 3) önce
çalışır. Katılımcının elinde o an yalnızca loglar vardır.

Bunun iki amacı var:

1. Log'la ne kadar ileri gidilebildiğini yaşamak.
2. Modül 3'te aynı olayı tek sorguyla görünce **farkı hissetmek**.

Sırayı değiştirmeyin; metriği önce verirseniz olay senaryosu 10 dakikada
biter ve öğretici değeri kalmaz.

## Bugünün riski

**Kaynak tüketimi.** Loki, Promtail, Prometheus, Grafana, Alertmanager ve
webhook alıcısı aynı anda ayağa kalkıyor. Küçük makinelerde imaj çekme
birkaç dakika sürebilir. Gün başında ön çekme yapın:

```bash
~/lab/ortam/on-cekme-listesi.txt   # icindeki imajlari docker pull edin
```

**Ağ politikası tuzağı (Modül 3).** Gün 8'de namespace'i kapattınız;
Prometheus `izleme` namespace'inde olduğu için `/metrics` uçlarına
erişemez ve hedefler DOWN kalır. **Bu bilerek bırakılmıştır** ve Lab 3
adım 4'ün konusudur. Katılımcı kendisi keşfetmeli; erken söylemeyin.

Aynı sebeple olay senaryosunun trafik üreteci de politikaya takılabilir;
Gün 8 çözümündeki `api-erisimi` politikası `app: olay-trafik` için izin
içerir.

**Alarm süresi.** `CacheZamanAsimi` kuralının `for: 2m` süresi var; arıza
enjekte edildikten sonra alarmın `firing` olması 2-4 dakika sürer. Bu
bekleme labın konusudur (`pending` → `firing` geçişi), sabırsızlanıp
`for`u düşürmeyin.

## Kapanış için

Son 30 dakikada iki şey yapın:

1. **Gün 1'deki değer akışı kâğıdını** tekrar açtırın. Aynı soruları
   bugünkü sistem için cevaplasınlar. Fark, on günün özetidir.
2. **Herkes bir aksiyon yazsın:** kendi işine döndüğünde ilk hafta
   yapacağı tek şey. Tek şey; liste değil.

## Başlamadan önce

Gün 9'u tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-10/gun-10-baslangic.sh
```

## Gün sonunda

```bash
~/lab/lablar/gun-10/dogrula.sh
```

44 kontrolün tamamı geçmeli. Doğrulama Loki ve Prometheus'a **küme
içinden** sorar; port-forward açık olması gerekmez.
