# Atolye — bes uretim senaryosu (ogrenci)

Cluster ayakta, `uygulama:1.4.0` yuklu. Onceki senaryoyu temizleyin.

| Senaryo | Belirti | Ilk bakacaginiz |
|---|---|---|
| 1 | CM yeni, pod eski env | `get cm` vs `exec printenv` |
| 2 | Running ama cevap yok | Ready sutunu; endpoints |
| 3 | Surekli restart | describe Events / probe |
| 4 | Bellek yuzunden oluyor | describe Last State Reason |
| 5 | Rollout takildi | `rollout status`; yeni pod Events |

```bash
cd senaryo-N
kubectl apply -f .
```
