# Gün 8 — Üretime Hazır Kubernetes ve Helm

**Müfredat amacı:** "Çalışıyor" ile "üretime hazır" arasındaki farkı kurmak:
konfigürasyon ayrımı, sağlık kontrolü, kaynak sınırı, kalıcı veri,
yetkilendirme ve paketleme.

**Gün sonu çıktısı:** Helm ile paketlenmiş, kaynak limitleri ve sağlık
kontrolleri tanımlı, kalıcı veriye sahip bir uygulama.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Konfigürasyon, secret ve sağlık kontrolü | [ConfigMap, Secret, probe](LAB-1-konfigurasyon-ve-probe.md) | 40 dk |
| 2 · Kaynak yönetimi ve storage | [Kaynak, QoS, PVC, HPA](LAB-2-kaynak-ve-depolama.md) | 45 dk |
| 3 · Yetkilendirme ve izolasyon | [RBAC ve NetworkPolicy](LAB-3-rbac-ve-ag-izolasyonu.md) | 30 dk |
| 4 · Helm ile paketleme | [Chart yazımı ve iki ortam](LAB-4-helm-paketleme.md) | 40 dk |

Toplam lab süresi: 155 dk.

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 09:55 | Modül 1 anlatım |
| 09:55 - 10:35 | Lab 1 |
| 10:35 - 10:50 | Ara |
| 10:50 - 11:30 | Modül 2 anlatım |
| 11:30 - 12:15 | Lab 2 |
| 12:15 - 13:10 | Öğle |
| 13:10 - 13:45 | Modül 3 anlatım |
| 13:45 - 14:15 | Lab 3 |
| 14:15 - 14:30 | Ara |
| 14:30 - 15:15 | Modül 4 anlatım |
| 15:15 - 15:55 | Lab 4 |
| 15:55 - 16:15 | Kapanış, `dogrula.sh` |

## Bugünün riski

**metrics-server.** Modül 2'nin HPA adımı buna bağlıdır. k3s ile birlikte
gelir ama bazen hazır olması bir dakika sürer. Gün başında kontrol edin:

```bash
kubectl top nodes
```

**Modül 3'ün Modül 2'yi bozması.** NetworkPolicy'yi uyguladıktan sonra
Modül 2'deki yük üreteci artık API'ye ulaşamaz. Bu bilerek bırakılmış bir
öğretme anıdır (Lab 3 adım 7) — katılımcı bunu kendisi keşfetmeli. Erken
söylemeyin.

**Modül 4'te namespace silme.** Lab 4 adım 8 `kubectl delete namespace ctech`
diyor. PVC de silinir, veri gider. Bu doğru davranıştır; Helm kurulumu
veriyi yeniden tohumlar. Ama katılımcı Modül 2'de yazdığı test kaydının
kaybolmasına şaşırabilir.

**Lab 4'ün süresi.** Şablon yazmak zaman alır. `api.yaml` bittikten sonra
kalan üç şablon aynı kalıptır; takılan katılımcıya `web.yaml`'ı eğitmen
birlikte yazsın, kalanı kendisi bitirsin.

## Başlamadan önce

Gün 7'yi tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-08/gun-08-baslangic.sh
```

## Gün sonunda

```bash
~/lab/lablar/gun-08/dogrula.sh
```

Doğrulama Modül 2'de veri kalıcılığını **gerçekten test eder**: kayıt yazar,
postgres pod'unu siler, kaydı tekrar okur. Bu yüzden bir dakika kadar sürer.
