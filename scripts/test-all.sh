#!/usr/bin/env bash
# Run every local test layer. Writes logs and one JUnit file under proof/phase1-local/tests. Exits non-zero on any failure.
# Layers: go, portal, helm lint + unit, terraform, ansible-lint, trivy IaC, gitleaks, integration (kind + ArgoCD).
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"; use_env local
T="${TEST_OUT:-proof/phase1-local/tests}"; mkdir -p "$T"
export TRIVY_CACHE_DIR="$(winpath "$ROOT")/.local/trivy-cache"
JX="$T/junit.xml"; CASES=""; FAILS=0; N=0
layer() { # name, command...
  local name="$1"; shift
  N=$((N+1)); local t0=$SECONDS
  if "$@" > "$T/$name.log" 2>&1; then echo "PASS  $name"; CASES+="<testcase classname=\"gpr\" name=\"$name\" time=\"$((SECONDS-t0))\"/>"
  else echo "FAIL  $name (see $T/$name.log)"; FAILS=$((FAILS+1)); CASES+="<testcase classname=\"gpr\" name=\"$name\" time=\"$((SECONDS-t0))\"><failure message=\"see $name.log\"/></testcase>"; fi
}
go_test()  { docker run --rm -v "$(winpath "$ROOT")/apps/sample-service:/src" -v gpr-gocache:/go/pkg/mod -w /src golang:1.27-alpine3.23 sh -c 'go vet ./... && go test -v ./...'; }
portal()   { (cd portal && npm ci --no-audit --no-fund && npm test); }
helm_lint(){ helm lint charts/sample-service && helm lint gitops/root && helm template t charts/sample-service -n apps >/dev/null && kubectl kustomize gitops/bootstrap/argocd >/dev/null; }
helm_unit(){ docker run --rm -v "$(winpath "$ROOT")/charts:/apps" helmunittest/helm-unittest:4.3.2-1.3.0 sample-service; }
tf_valid() { tf init -input=false -backend=false >/dev/null && tf fmt -check -recursive && tf validate; }
ansible_lint() { docker run --rm -v "$(winpath "$ROOT")/ansible:/data" -w /data pipelinecomponents/ansible-lint:latest ansible-lint site.yml; }
trivy_iac(){ trivy config --severity HIGH,CRITICAL --exit-code 1 --ignorefile .trivyignore --skip-dirs .local --skip-dirs portal/node_modules --skip-dirs proof .; }
leaks()    { docker run --rm -v "$(winpath "$ROOT"):/repo" zricethezav/gitleaks:v8.30.1 git /repo --no-banner --redact; }
integration() { bash tests/integration.sh; }

layer go-unit go_test
layer portal-unit portal
layer helm-lint helm_lint
layer helm-unittest helm_unit
layer terraform-validate tf_valid
layer ansible-lint ansible_lint
layer trivy-iac-scan trivy_iac
layer gitleaks leaks
layer integration-kind-argocd integration
echo "<?xml version=\"1.0\"?><testsuite name=\"gitops-paved-road\" tests=\"$N\" failures=\"$FAILS\">$CASES</testsuite>" > "$JX"
echo "layers: $N, failed: $FAILS"
exit "$FAILS"
