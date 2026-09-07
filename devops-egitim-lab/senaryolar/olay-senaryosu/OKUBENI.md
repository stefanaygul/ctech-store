# Olay senaryosu - kok neden analizi

Bu bir lab degil, bir **nobet vakasi**. Size bir destek kaydi verildi. Kok nedeni bulun.

---

## Destek kaydi CTECH-3391

**Baslik:** Urun listesi ara sira hata veriyor
**Onem:** Yuksek
**Bildiren:** Musteri hizmetleri

> Musteriler magaza sayfasini actiginda bazen "bir seyler ters gitti" hatasi aliyor.
> Sayfayi yenileyince genelde duzeliyor. Siparis olusturma calisiyor, odeme calisiyor.
> Dun aksamdan beri boyle. Ne degistigini bilmiyoruz.

---

## Elinizde ne var

| Kaynak | Nasil ulasilir |
|---|---|
| Uygulama loglari | `kubectl -n ctech logs -l app=api` ya da Grafana Explore |
| Metrikler | Prometheus `http://<node-ip>:30090`, Grafana `http://<node-ip>:30300` |
| Cluster durumu | `kubectl -n ctech get pods,svc,hpa` |
| Veri tabani | `kubectl -n ctech exec deploy/postgres -- psql -U ctech -d ctech` |
| Correlation id arama | `./araclar/olay-log-ara.sh <correlation-id>` |

## Beklenen cikti

Bir sayfa. Su bes basligi doldurun:

1. **Belirti** - kullanicinin gordugu sey, sayilarla.
2. **Etki** - isteklerin yuzde kaci, hangi uc nokta, ne zamandan beri.
3. **Kok neden** - tek cumle. "X yavas" yetmez; hangi bilesenin hangi davranisi.
4. **Kanit** - kok nedeni gosteren log satiri ya da metrik. Kopyalayin.
5. **Kalici cozum onerisi** - kodda ya da yapilandirmada ne degismeli.

## Kurallar

- Once **olcun**, sonra tahmin edin. "Herhalde veri tabani" cumlesi kanit degildir.
- Bir bileseni "saglikli" ilan etmeden once bunu gosteren bir cikti alin.
- 45 dakikaniz var. 30. dakikada kok nedeni bulamadiysaniz egitmenden ipucu isteyin.
- `cozum.md` dosyasina bakmayin.

## Baslatma

Egitmen su komutu calistirir; siz calistirmayin:

```bash
./senaryolar/olay-senaryosu/baslat.sh
```
