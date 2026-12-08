#!/usr/bin/env bash
# Local stand-in for Secrets Manager: a generated secret file becomes a Kubernetes Secret that a pod reads.
# Prints only the length and a hash of the value, never the value.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"; use_env local
OUT="${1:-proof/phase1-local/logs/secrets.txt}"
head -c 18 /dev/urandom | base64 | tr -d '=+/\n' > .local/demo-api-key
kubectl -n apps create secret generic demo-api-key --from-file=value=.local/demo-api-key --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl -n apps delete pod secret-reader --ignore-not-found >/dev/null
kubectl -n apps run secret-reader --image=busybox:1.37 --restart=Never --overrides='{"spec":{"containers":[{"name":"secret-reader","image":"busybox:1.37","command":["sh","-c","printf \"length: \"; wc -c < /secret/value; printf \"sha256: \"; sha256sum /secret/value | cut -c1-16"],"volumeMounts":[{"name":"s","mountPath":"/secret","readOnly":true}]}],"volumes":[{"name":"s","secret":{"secretName":"demo-api-key"}}]}}' >/dev/null
for i in $(seq 1 30); do [ "$(kubectl -n apps get pod secret-reader -o jsonpath='{.status.phase}')" = Succeeded ] && break; sleep 3; done
{ echo "# local secret read by a pod (value not shown)"; kubectl -n apps logs secret-reader; echo "expected sha256: $(sha256sum .local/demo-api-key | cut -c1-16)"; } | tee "$OUT"
kubectl -n apps delete pod secret-reader >/dev/null
