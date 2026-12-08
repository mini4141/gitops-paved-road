#!/usr/bin/env bash
# Integration: the kind cluster runs ArgoCD, every application is Synced and Healthy, and the service answers.
set -euo pipefail
source "$(dirname "$0")/../scripts/lib.sh"
use_env local
echo "== applications"
for i in $(seq 1 90); do
  bad="$(kubectl -n argocd get applications -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.sync.status}{" "}{.status.health.status}{"\n"}{end}' | grep -v ' Synced Healthy$' || true)"
  [ -z "$bad" ] && break; sleep 10
done
kubectl -n argocd get applications
[ -z "$bad" ] || { echo "not ready: $bad"; exit 1; }
echo "== service through a port-forward"
kubectl -n apps rollout status deploy/sample-service --timeout=120s
kubectl -n apps port-forward svc/sample-service 18080:80 >/dev/null 2>&1 &
PF=$!; trap 'kill $PF 2>/dev/null' EXIT; sleep 3
curl -fsS http://127.0.0.1:18080/healthz; echo
curl -fsS http://127.0.0.1:18080/hello; echo
echo "== network policies"
kubectl -n apps get networkpolicy
echo "== servicemonitor"
kubectl -n apps get servicemonitor sample-service
