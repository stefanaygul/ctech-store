# Atolye — bes bozuk manifest (ogrenci)

Her vaka ayri dizin. Cluster ayakta, `uygulama:1.4.0` yuklu olmali.
Onceki vakayi temizleyin: `kubectl delete -f .` (dizinde).

| Vaka | Belirti | Ilk bakacaginiz |
|---|---|---|
| 1 | apply ayristirma hatasi | hata satir numarasi |
| 2 | ImagePullBackOff | `describe` Events |
| 3 | Running ama cevap yok | `kubectl get endpoints web` |
| 4 | CrashLoopBackOff | `kubectl logs <pod> --previous` |
| 5 | no matches for kind | `kubectl api-resources \| grep deploy` |

```bash
cd vaka-N
kubectl apply -f .
kubectl get pods
# teshis...
```
