# SLI, SLO ve alarm politikası

Gün 10 Modül 4 labının çıktısı.

## SLI — ölçtüğümüz şey

```
basarili_istek_orani =
  sum(rate(ctech_http_requests_total{status!~"5.."}[30d]))
  / sum(rate(ctech_http_requests_total[30d]))
```

Sağlık kontrolü trafiği bu orandan çıkarılmalıdır; yoksa gerçek kullanıcı
deneyimi seyreltilir ve SLI iyimser görünür.

## SLO — hedefimiz

**%99,5 başarılı istek oranı, 30 günlük pencerede.**

Neden %99,99 değil:

| SLO | 30 günde izin verilen kesinti | Bizim için |
|---|---|---|
| %99 | 7 sa 12 dk | Fazla gevşek |
| **%99,5** | **3 sa 36 dk** | **Seçilen** |
| %99,9 | 43 dk | Şu anki mimariyle ulaşılabilir değil |
| %99,99 | 4 dk 19 sn | Çoklu bölge, otomatik yük devretme gerekir |

%99,99 kötü bir varsayılandır çünkü maliyeti mimaridedir, çabada değil.
Tek bölgede çalışan, tek replica veri tabanı olan bir sistem o hedefi
tutturamaz; hedefi yazmak sistemi değiştirmez.

## Error budget

%99,5 SLO, 30 günde **%0,5 hata payı** = yaklaşık 3 saat 36 dakika.

Bütçe tükendiğinde:

1. Yeni özellik geliştirme durur.
2. Ekip güvenilirlik işlerine döner.
3. Bütçe bir sonraki pencerede sıfırlanır.

**Error budget'ın değeri:** "Ne zaman özellik geliştirmeyi bırakmalıyız"
sorusuna sayısal cevap verir. Tartışmayı fikirden veriye taşır.

## Alarm sınıflandırması

| Alarm | Çaldığında insan bir şey yapabilir mi | Gece uyandırmaya değer mi | Kullanıcı hissediyor mu | **Sınıf** |
|---|---|---|---|---|
| `ApiKapali` | Evet | Evet | Evet | **Page** |
| `YuksekHataOrani` | Evet | Evet | Evet | **Page** |
| `YavasYanit` | Kısmen | Hayır | Evet | **Ticket** |
| `CacheZamanAsimi` | Evet | Hayır | Dolaylı | **Ticket** |

| Sınıf | Ne zaman | Nereye gider |
|---|---|---|
| **Page** | Kullanıcı etkileniyor ve müdahale gerekiyor | Telefon, PagerDuty |
| **Ticket** | Önemli, mesai saatinde bakılabilir | Jira, e-posta |
| **Dashboard** | İzlenir, bildirim üretmez | Grafana |

## Alert fatigue

Üç soruya da "hayır" cevabı verilen alarm silinir ya da dashboard paneline
dönüştürülür.

**Sürekli çalan alarm, çalmayan alarmdan kötüdür** — çünkü insanlar bakmayı
bırakır ve gerçek olayı da kaçırır. `for:` süresi bunun ilk savunmasıdır:
anlık sıçrama alarm değildir.

Ölçüt: bir alarm ayda ikiden fazla çalıyor ve her seferinde "önemli değilmiş"
deniyorsa, o alarm yanlıştır. Eşiği değil, alarmın kendisini sorgulayın.
