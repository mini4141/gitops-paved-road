#!/usr/bin/env bash
# The paved-road pipeline from this PC: test, gitleaks, build, Trivy gate, SBOM, push, bump the tag in Git.
# ArgoCD then syncs the new tag. GitHub Actions runs the same checks without cloud credentials.
# Usage: pipeline.sh local|cloud [--no-git]
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
TARGET="${1:?local|cloud}"; NOGIT="${2:-}"
use_env "$TARGET"
APP=apps/sample-service
TAG="v$(date -u +%Y%m%d%H%M%S)"
OUT="${PIPELINE_OUT:-.local/pipeline}"; mkdir -p "$OUT"
export TRIVY_CACHE_DIR="$(winpath "$ROOT")/.local/trivy-cache"

if [ "$TARGET" = local ]; then REPO="localhost:5001/sample-service"; else REPO="$(tfout ecr_repository)"; fi
IMG="$REPO:$TAG"
step() { echo; echo "== [$(date -u +%H:%M:%S)] $*"; }
{
  step "1/7 unit test"
  docker run --rm -v "$(winpath "$ROOT")/$APP:/src" -v gpr-gocache:/go/pkg/mod -w /src golang:1.27-alpine3.23 go test ./...
  step "2/7 gitleaks (secrets in git history)"
  docker run --rm -v "$(winpath "$ROOT"):/repo" zricethezav/gitleaks:v8.30.1 git /repo --no-banner --redact
  step "3/7 build $IMG"
  docker build -q -t "$IMG" "$APP"
  step "4/7 Trivy image gate (HIGH,CRITICAL, fixable)"
  trivy image --quiet --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 "$IMG"
  echo "trivy gate passed"
  step "5/7 SBOM with Syft"
  docker save "$IMG" -o "$(winpath "$ROOT")/.local/image.tar"
  docker run --rm -v "$(winpath "$ROOT")/.local:/work" anchore/syft:v1.57.2 "docker-archive:/work/image.tar" -o "cyclonedx-json=/work/sbom.json" -q
  python_count="$(grep -o '"purl"' .local/sbom.json | wc -l)"; echo "sbom components: $python_count"
  cp .local/sbom.json "$OUT/sbom.cdx.json"; rm -f .local/image.tar
  step "6/7 push"
  if [ "$TARGET" = cloud ]; then
    aws ecr get-login-password | docker login --username AWS --password-stdin "${REPO%%/*}" >/dev/null
  fi
  docker push -q "$IMG"
  step "7/7 bump the image tag in gitops/envs/$TARGET"
  F="gitops/envs/$TARGET/sample-service.yaml"
  [ "$(git branch --show-current)" = main ] || { echo "not on main: image pushed, tag not bumped"; exit 0; }
  sed -i -E "s#^(  repository: ).*#\1$REPO#; s#^(  tag: ).*#\1$TAG#" "$F"
  cat "$F"
} 2>&1 | tee "$OUT/pipeline-$TARGET.log"
rc=${PIPESTATUS[0]}; [ "$rc" = 0 ] || exit "$rc"

if [ "$NOGIT" != "--no-git" ] && [ "$(git branch --show-current)" = main ]; then
  git add "gitops/envs/$TARGET/sample-service.yaml"
  git commit -qm "chore: deploy sample-service $TAG to $TARGET" || true
  git push -q origin main
  echo "pushed $(git rev-parse --short HEAD); ArgoCD will sync $TAG"
fi
echo "$TAG" > .local/last-tag.txt
