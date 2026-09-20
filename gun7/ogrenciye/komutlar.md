# Gun 7 — ogrenci komut listesi

```bash
# cluster
kind create cluster --name egitim --config kind-config.yaml
kind delete cluster --name egitim
kind load docker-image uygulama:1.4.0 uygulama:1.5.0 --name egitim

# gunluk
kubectl get pods -o wide
kubectl get all
kubectl describe pod <ad>
kubectl logs <pod> --previous
kubectl exec -it <pod> -- sh
kubectl explain deployment.spec.template
kubectl api-resources
kubectl apply -f dosya.yaml --dry-run=client -o yaml
kubectl rollout status deployment/web
kubectl rollout undo deployment/web
kubectl delete -f dosya.yaml
kubectl get endpoints web
```

Tarayici: http://localhost:8080 (NodePort 30080 -> host 8080)
