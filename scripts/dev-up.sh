#!/usr/bin/env bash
# Phase 1: local kind cluster with a local registry, ArgoCD and the app-of-apps. Idempotent.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"; use_env local; mkdir -p .local

if ! docker ps -a --format '{{.Names}}' | grep -qx gpr-registry; then
  docker run -d --restart=no --name gpr-registry --label project=gpr -p 127.0.0.1:5001:5000 registry:2 >/dev/null
fi
docker start gpr-registry >/dev/null 2>&1 || true

if ! kind get clusters 2>/dev/null | grep -qx gpr; then
  kind create cluster --name gpr --config "$(winpath "$ROOT")/kind/kind.yaml" --kubeconfig "$KUBECONFIG" --wait 120s
fi
kind export kubeconfig --name gpr --kubeconfig "$KUBECONFIG" >/dev/null
docker network connect kind gpr-registry 2>/dev/null || true
for node in $(kind get nodes --name gpr); do
  docker exec "$node" mkdir -p /etc/containerd/certs.d/localhost:5001
  printf '[host."http://gpr-registry:5000"]\n' | docker exec -i "$node" sh -c 'cat > /etc/containerd/certs.d/localhost:5001/hosts.toml'
done

echo "== ArgoCD"
kubectl apply -k "$(winpath "$ROOT")/gitops/bootstrap/argocd" --server-side --force-conflicts >/dev/null
kubectl -n argocd rollout status deploy/argocd-server deploy/argocd-repo-server deploy/argocd-applicationset-controller --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

echo "== first image, then the app-of-apps"
"$ROOT/scripts/pipeline.sh" local
kubectl apply -k "$(winpath "$ROOT")/gitops/bootstrap/root/local" >/dev/null
echo "dev-up done. Watch: kubectl -n argocd get applications"
