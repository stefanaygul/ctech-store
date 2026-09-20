#!/bin/sh
# Kyverno'nun imza dogrulamasi (verifyImages) icin registry'ye erismesi gerekir:
#  - lab registry HTTP  -> --allowInsecureRegistry=true (manifestte false gelir; DEGISTIRILIR)
#  - registry private   -> kyverno namespace'indeki registry-giris pull secret'i
# Idempotent: tekrar calistirmak zarar vermez.
set -eu
DEP=deploy/kyverno-admission-controller
ARGS=$(kubectl -n kyverno get $DEP -o json | python3 -c "
import sys,json
d=json.load(sys.stdin); args=d['spec']['template']['spec']['containers'][0]['args']
args=[a for a in args if not a.startswith('--allowInsecureRegistry') and not a.startswith('--imagePullSecrets')]
args+=['--allowInsecureRegistry=true','--imagePullSecrets=registry-giris']
print(json.dumps(args))")
kubectl -n kyverno patch $DEP --type=json -p "[{\"op\":\"replace\",\"path\":\"/spec/template/spec/containers/0/args\",\"value\":$ARGS}]"
kubectl -n kyverno rollout status $DEP --timeout=120s
kubectl -n kyverno get $DEP -o jsonpath='{.spec.template.spec.containers[0].args}' | tr ',' '\n' | grep -iE 'insecure|pull'
