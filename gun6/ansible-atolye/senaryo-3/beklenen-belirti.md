# senaryo-3 - beklenen belirti

Ilk kosu kurar. `group_vars/web.yml`'de `site_port` 8080 -> 8081 yapilip
tekrar kosulunca `site yapilandirmasi` `changed`, dosya guncel - ama nginx
eski portu dinliyor; `curl :8081` baglanamaz, `:8080` cevap verir.
Handler tanimli, kimse cagirmiyor: ciktida "RUNNING HANDLER" satiri yok.

GERCEK CIKTI: DOGRULANMADI - ikinci kosunun ciktisini ve curl sonucunu
cikti.txt olarak kaydedin.
