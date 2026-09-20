# Gun 8 — ogrenci komut listesi

```bash
kubectl get configmap uygulama-ayar -o yaml
kubectl get secret uygulama-secret -o jsonpath='{.data.DB_PASSWORD}' | base64 -d
kubectl exec -it <pod> -- env
kubectl rollout restart deployment/web
kubectl rollout status deployment/web
kubectl rollout history deployment/web
kubectl rollout undo deployment/web --to-revision=2
kubectl describe pod <pod>
kubectl top pod
kubectl get jobs
kubectl get cronjobs
kubectl logs job/db-migration-1-5-0
kubectl wait --for=condition=complete job/<ad> --timeout=300s
kubectl create job --from=cronjob/<ad> manuel-tetikleme
kubectl logs <pod> -c <container-adi>
kubectl get hpa
kubectl describe hpa web
helm list -A
helm history web-prod -n prod
```
