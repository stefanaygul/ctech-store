# Gun 9 - Komut ozeti (dagitilacak)

## Dagitim sonrasi dogrulama
```
kubectl rollout status deployment/web -n test --timeout=180s
kubectl rollout undo deployment/web -n test
helm history web -n test ; helm rollback web <rev> -n test
```

## Argo CD
```
kubectl -n argocd port-forward svc/argocd-server 8083:443     # https://localhost:8083
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
kubectl apply -f uygulamalar/web-test.yaml
kubectl -n argocd get applications
argocd app get web-test --refresh        # CLI (istege bagli)
argocd app set web-test --sync-policy none   # acil durum: ajani durdur
```

## Promosyon
```
cp ortamlar/test/surum.yaml ortamlar/uretim/surum.yaml
git checkout -b promosyon/<surum> && git commit -am "uretim: <surum>" && git push -u origin promosyon/<surum>
```

## RBAC
```
kubectl auth can-i <fiil> <kaynak> --as=system:serviceaccount:<ns>:<sa> -n <ns>
kubectl auth can-i --list --as=system:serviceaccount:<ns>:<sa> -n <ns>
```

## Kyverno
```
kubectl get clusterpolicy
kubectl get policyreport -A
kubectl describe clusterpolicy <ad>
```

## Tarama / SBOM / imza
```
gitleaks git . --verbose --redact              # gecmis dahil
trivy fs --scanners vuln --severity HIGH,CRITICAL .
syft <image> -o spdx-json > sbom.json
cosign sign --key cosign.key <image>@<digest>
cosign verify --key cosign.pub <image>
```
