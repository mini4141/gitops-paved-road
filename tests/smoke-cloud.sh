#!/usr/bin/env bash
# Smoke test against the cloud load balancer: health, hello, metrics, then the ArgoCD applications.
set -euo pipefail
source "$(dirname "$0")/../scripts/lib.sh"
use_env cloud
LB="$(kubectl -n apps get svc sample-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
echo "load balancer: http://$LB"
curl -fsS -m 10 "http://$LB/healthz"; echo
curl -fsS -m 10 "http://$LB/hello"; echo
curl -fsS -m 10 "http://$LB/metrics" | grep -E '^http_requests_total' | head -3
kubectl -n argocd get applications
kubectl -n argocd get applications --no-headers | grep -v ' Synced *Healthy' && { echo "applications not ready"; exit 1; } || echo "all applications Synced and Healthy"
