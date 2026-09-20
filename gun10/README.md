# Gun 10 - Gozlemlenebilirlik: Istio, Log, Metrik ve Uyari

| Dosya | Ne icin |
|---|---|
| `04-kavramlar.md` | Kavram notlari |
| `ogrenciye/komutlar.md` | Derste kullanilan komutlar |
| `ogrenciye/sorgular.md` | PromQL / LogQL sorgulari |
| `ogrenciye/genis-uygulama-yonergesi.md` | Uctan uca uygulama yonergesi |
| `kurulum/` | Hazirlik betikleri (00 image cek, 01 repo hazirla, 02 yigin kur, 03 kaldir, 04 uygulama), uyari kurali yukleyici. `istio-1.31.0/` dizinini siz indirirsiniz. |
| `izleme/` | promtail degerleri, telemetry (iz ornekleme), yuk uretici, uyari kurallari, Grafana dashboard JSON + yukleyici, loki-sorgu.sh |
| `uygulama-guncelleme/` | 1.7.0: JSON loglu web (server.js, package*.json), frontend/ |
| `chart-guncelleme/`, `ortamlar-guncelleme/` | chart 0.3.0 (frontend), surum.yaml (iki etiket) |
| `pipeline-adim-5-gun10.yml` | Gun 10 pipeline (iki image build/imza/SBOM) |

Yigin: Istio (demo profili) -> Prometheus + Kiali -> Loki + promtail -> Grafana -> Jaeger + Telemetry.
`kurulum/02-yigin-kur.sh` hepsini kurar; derste ayni adimlar tek tek yapildi.
