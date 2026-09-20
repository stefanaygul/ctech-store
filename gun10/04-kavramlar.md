# Gun 10 - Kavramlar (kisa anlatim notlari)

**Uc sinyal.** Log: ne oldu? (en ayrintili, en pahali). Metrik: ne kadar? (ucuz, hizli; uyarilar buna kurulur). Iz: nerede? (istegin servisler arasi yolculugu). Olayda: metrik fark ettirir, iz yeri gosterir, log sebebi anlatir.

**Servis mesh (Istio).** Her pod'a bir proxy container (sidecar, Envoy). Tum gelen/giden trafik proxy'den gecer; proxy sayar, sureyi olcer, hatayi kaydeder. Uygulama kodunda sifir degisiklik (istisna: iz basliklarini giden istege kopyalamak). Bedel: pod basina ek container, milisaniye gecikme, isletim yuku. Kontrol duzlemi (istiod) yapilandirmayi proxy'lere dagitir.

**Sidecar enjeksiyonu.** Namespace etiketi `istio-injection=enabled` -> YENI pod'lara proxy eklenir. Mevcut pod'lar degismez; yeniden baslatmak gerekir (Gun 8'deki "nesneyi olusturmak ile calismasini saglamak ayri" tuzagi). READY 1/1 -> 2/2.

**Hazir gelen telemetri.** `istio_requests_total` (sayac; etiketler: destination_service, destination_version, response_code, source_workload), `istio_request_duration_milliseconds` (histogram). `reporter="source"|"destination"`: ayni istek iki proxy'de sayilir. Kiali servis grafigi bu metriklerden cizilir.

**Log toplama.** Container stdout'a yazar -> node'da dosya (dondurulur, pod silinince gider) -> DaemonSet toplayici (promtail) pod etiketlerini ekleyip merkeze (Loki) gonderir -> sorgu arayuzu (Grafana Explore). Uygulama dogrudan merkeze gondermesin (altyapiya bagimlilik).

**Yapilandirilmis log.** Satir = JSON: zaman, seviye, servis, istek_id, trace_id, mesaj, alanlar. `istek_id` (x-request-id): bir istegin tum satirlari. `trace_id`: iz ile log'u baglar. LogQL: `{namespace="uretim"} | json | istek_id="..."`.

**Saklama/maliyet.** Katmanli saklama; ayrintili seviye uretimde kapali (ConfigMap'ten LOG_LEVEL, `rollout restart`); gurultu (probe istekleri) toplayicida filtrelenir; denetim loglari ayri.

**Pull modeli (Prometheus).** Uygulama metrik gondermez; `/metrics` ucunu yayinlar, sunucu gelip alir. Hedefler cluster API'den otomatik kesfedilir (yeni pod kendiliginden listeye girer). Hedef cekilemiyorsa = dusmus.

**Sayac tuzagi.** Ham `istio_requests_total` surekli artar, anlamsiz. `rate(...[5m])`: saniyelik artis. `sum(...) by (destination_service)`: servis bazinda topla. Gecikme: `histogram_quantile(0.99, ...)`. Ortalama yaniltir (99 istek 10 ms + 1 istek 5 sn -> ortalama 60 ms).

**Hangi metrikler.** Trafik alan servis: istek sayisi, hata sayisi, gecikme dagilimi. Kaynak: kullanim, doygunluk, hata. Is metrigi (siparis sayisi) teknik metrikten once haber verir.

**Dashboard.** Ust satir dort sayi: istek hizi, hata orani, 99. dilim gecikme, doygunluk. Her panel bir soruya cevap; cevapsiz panel silinir. Ekip basina bir dashboard. Tanim JSON dosyasi repoda (GitOps ile dagitilir).

**Dagitik iz (Jaeger).** Istek = iz; her servis adimi = span. Cubuklarin uzunlugu sureyi gosterir; en uzun alt adim = darbogaz. Sidecar span uretir; uygulama basliklari (x-request-id, x-b3-*, traceparent) giden istege kopyalamali; yoksa zincir kopar.

**Uyari tasarimi.** Kullanicinin hissettigine (hata orani, gecikme) uyari kur, kaynak kullanimina degil. Her uyarinin eylemi olsun. Mesaj uc sey: ne oldu, kimi etkiliyor, ilk adim. `for:` ile anlik sicrama uyarmasin. Gece uyandiran / mesai ici ayrimi (severity). Olcut: uyarilarin kacina mudahale edildi.

**SLO ve hata butcesi.** Olcut (basarili istek orani) -> hedef (%99.5) -> kalan %0.5 hata butcesi. Butce varsa hizlan (daha sik dagitim), tukendiyse yeni ozellik durur. "Hizli mi dikkatli mi" tartismasini sayiya baglar.

**Olay mudahalesi.** Kim mudahale edecek onceden belli. Once etkiyi durdur (geri al), sonra sebep. Iletisim ayri kisi. Olay kaydi: basladi / fark edildi / cozuldu. Olay sonrasi inceleme: suclamayan dil, zaman cizelgesi, fark edilme suresi, katkida bulunan etkenler, sahipli ve tarihli aksiyonlar, paylasilir. "Sorunu kullanicidan once siz mi fark ettiniz?"
