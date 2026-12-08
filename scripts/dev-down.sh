#!/usr/bin/env bash
# Remove everything dev-up.sh created on this machine: kind cluster, registry, built images, build cache.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
kind delete cluster --name gpr 2>&1 || true
docker rm -f gpr-registry >/dev/null 2>&1 || true
docker images --format '{{.Repository}}:{{.Tag}}' | grep -E '^(localhost:5001/sample-service|sample-service|gpr-)' | xargs -r docker rmi -f >/dev/null 2>&1 || true
for img in zricethezav/gitleaks anchore/syft helmunittest/helm-unittest registry mcr.microsoft.com/playwright; do
  docker images --format '{{.Repository}}:{{.Tag}}' | grep -E "^$img" | xargs -r docker rmi -f >/dev/null 2>&1 || true
done
docker volume rm gpr-gocache >/dev/null 2>&1 || true
docker builder prune -f >/dev/null 2>&1 || true
echo "dev-down done"
