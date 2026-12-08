#!/usr/bin/env bash
# Headline behaviour: change the sample service, commit, run the pipeline, and watch ArgoCD roll the new tag out.
# Usage: demo-headline.sh local|cloud [out-file]
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
TARGET="${1:?local|cloud}"; use_env "$TARGET"
OUT="${2:-.local/headline.txt}"; mkdir -p "$(dirname "$OUT")"
NS=apps
{
  echo "# commit to sync ($TARGET) started $(date -u +%H:%M:%SZ)"
  echo "== before"; kubectl -n "$NS" get deploy sample-service -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
  N="$(grep -c . apps/sample-service/CHANGELOG.md 2>/dev/null || echo 0)"
  echo "- change $((N+1)) at $(date -u +%H:%M:%SZ)" >> apps/sample-service/CHANGELOG.md
  git add apps/sample-service/CHANGELOG.md && git commit -qm "feat: sample service change $((N+1))"
  echo "== pipeline"
  ./scripts/pipeline.sh "$TARGET" | grep -E '^(==|trivy|sbom|pushed|  tag|  repository)'
  TAG="$(cat .local/last-tag.txt)"
  echo "== waiting for ArgoCD to roll out $TAG"
  kubectl -n argocd annotate application root sample-service argocd.argoproj.io/refresh=hard --overwrite >/dev/null
  for i in $(seq 1 60); do
    img="$(kubectl -n "$NS" get deploy sample-service -o jsonpath='{.spec.template.spec.containers[0].image}')"
    ready="$(kubectl -n "$NS" get deploy sample-service -o jsonpath='{.status.readyReplicas}/{.status.replicas} {.status.updatedReplicas}')"
    [[ "$img" == *"$TAG" && "$ready" == "2/2 2" ]] && break; sleep 5
  done
  echo "deployed image: $img  ready: $ready"
  kubectl -n argocd get applications sample-service
  echo "== running version"
  kubectl -n "$NS" get pods -l app.kubernetes.io/name=sample-service -o custom-columns=POD:.metadata.name,IMAGE:.spec.containers[0].image,READY:.status.containerStatuses[0].ready
  echo "# finished $(date -u +%H:%M:%SZ)"
} 2>&1 | tee "$OUT"
