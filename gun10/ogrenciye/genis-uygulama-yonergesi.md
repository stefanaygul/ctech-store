# Genis uygulama: uctan uca gozlemlenebilirlik (40 dk)

Her adimdan sonra sohbete "tamam" yazin. Sorgular: `sorgular.md`.

1. **Yuk ve ilk sorgu (5 dk).** Uygulamaya yuk bindirin (yuk-uret.yaml). Prometheus'ta istek hizi: `sum(rate(istio_requests_total{reporter="destination"}[2m])) by (destination_service)`
2. **Uc sorgu (6 dk).** Hata orani ve 99. dilim gecikme sorgularini yazin. Ucunun de sonuc verdigini dogrulayin. Ortalamayi da hesaplayip p99 ile karsilastirin.
3. **Dashboard (4 dk).** Uc sorguyu bir dashboard'a stat panel olarak yerlestirin. Panel basligi = cevapladigi soru.
4. **Hatali surum (5 dk).** gitops reposunda `ortamlar/uretim/values.yaml` -> `hataOrani: "0.3"`, commit, push. Argo uygulasin. Panellerde hata orani yukselsin.
5. **Uyari (5 dk).** Hata oranina uyari kurali (`for: 1m`). Prometheus > Alerts'te pending -> firing gorun.
6. **Iz (7 dk).** Jaeger'da hatali ya da yavas bir istegi bulun. **Hangi adimda sorun var?** traceID'yi kopyalayin.
7. **Log korelasyonu (5 dk).** Grafana Explore > Loki: `{namespace="uretim"} | json | trace_id="<traceID>"`. Sebebi okuyun (`hata` alani).
8. **Geri alma (3 dk).** Repoda commit'i geri alin (`git revert`). Argo uygulasin. Uyari kapansin, paneller normale donsun.

**Kapanis sorusu:** Bu zincirde her adimi hangi sinyal cozdu?
