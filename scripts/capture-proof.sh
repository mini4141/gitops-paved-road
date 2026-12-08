#!/usr/bin/env bash
# Capture proof for a phase: logs from the running cluster plus headless screenshots. Usage: capture-proof.sh phase1|phase2
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
case "${1:?phase1|phase2}" in
  phase1) use_env local; P=proof/phase1-local; PFX="" ;;
  phase2) use_env cloud; P=proof/phase2-cloud; PFX="cloud-" ;;
  *) echo "phase1|phase2"; exit 2 ;;
esac
mkdir -p "$P/logs" "$P/screenshots"
PIDS=()
cleanup() { for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done; }
trap cleanup EXIT
pf() { kubectl port-forward -n "$1" "$2" "$3" >/dev/null 2>&1 & PIDS+=($!); }

ARGOCD_PASSWORD="$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"; export ARGOCD_PASSWORD
pf argocd svc/argocd-server 8081:80
pf monitoring svc/kube-prometheus-stack-grafana 3001:80
pf monitoring svc/kube-prometheus-stack-prometheus 9090:9090
pf monitoring svc/loki 3100:3100
pf apps svc/sample-service 8080:80
sleep 6

echo "== traffic"
for i in $(seq 1 300); do curl -fsS http://127.0.0.1:8080/hello >/dev/null; curl -fsS http://127.0.0.1:8080/healthz >/dev/null; done
sleep 30  # let Prometheus scrape and Alloy ship logs

echo "== portal"
(cd portal && npm ci --no-audit --no-fund >/dev/null && npm run build >/dev/null)
ARGOCD_URL=http://127.0.0.1:8081 PORT=3010 node portal/dist/server.js > "$P/logs/portal.log" 2>&1 & PIDS+=($!)
sleep 3

echo "== logs"
{ kubectl -n argocd get applications -o wide; echo; kubectl get pods -A -o wide | grep -E 'argocd|monitoring|apps' ; } > "$P/logs/argocd-and-pods.txt"
kubectl -n apps get networkpolicy,servicemonitor,svc,sa > "$P/logs/apps-resources.txt"
curl -fsS "http://127.0.0.1:9090/api/v1/query?query=sum%20by%20(path)%20(rate(http_requests_total%7Bnamespace%3D%22apps%22%7D%5B1m%5D))" > "$P/logs/prometheus-request-rate.json"
curl -fsS -G "http://127.0.0.1:3100/loki/api/v1/query_range" --data-urlencode 'query={namespace="apps",app="sample-service"}' --data-urlencode 'limit=8' --data-urlencode "start=$(( $(date +%s) - 900 ))000000000" > "$P/logs/loki-query.json"
curl -fsS http://127.0.0.1:3010/api/apps > "$P/logs/portal-api-apps.json"
curl -fsS http://127.0.0.1:8080/hello > "$P/logs/service-hello.json"
cp ".local/pipeline/pipeline-$GPR_ENV.log" "$P/logs/" 2>/dev/null || true
cp .local/pipeline/sbom.cdx.json "$P/logs/sbom.cdx.json" 2>/dev/null || true
[ -f "$P/tests/helm-lint.log" ] && cp "$P/tests/helm-lint.log" "$P/logs/helm-lint.txt" || true

echo "== screenshots"
RUN="$(gh run list --branch main --status success --limit 1 --json databaseId --jq '.[0].databaseId')"
BLOCKED="$(gh run list --branch demo/vulnerable --status failure --limit 1 --json databaseId --jq '.[0].databaseId')"
SPEC=.local/shots-spec.json
cat > "$SPEC" <<JSON
[
 {"file":"01-${PFX}pipeline.png","url":"$REPO_URL/actions/runs/$RUN","waitFor":"build-test-scan","settleMs":3000},
 {"file":"02-${PFX}argocd.png","url":"http://127.0.0.1:8081/login","login":{"user":"input[name=username]","pass":"input[type=password]","submit":"button[type=submit]","then":"http://127.0.0.1:8081/applications"},"waitFor":"sample-service","settleMs":6000},
 {"file":"02b-${PFX}argocd-sample-service.png","url":"http://127.0.0.1:8081/applications/argocd/sample-service?resource=","waitFor":"sample-service","settleMs":6000},
 {"file":"03-${PFX}grafana.png","url":"http://127.0.0.1:3001/d/sample-service/sample-service?orgId=1&from=now-15m&to=now&kiosk","waitFor":"Request rate","settleMs":9000},
 {"file":"04-${PFX}portal.png","url":"http://127.0.0.1:3010/","waitFor":"sample-service","settleMs":1500}
]
JSON
if [ "$PFX" = "" ] && [ -n "$BLOCKED" ]; then
  sed -i "s#^\]#,{\"file\":\"05-trivy-blocked-pipeline.png\",\"url\":\"$REPO_URL/actions/runs/$BLOCKED\",\"waitFor\":\"build-test-scan\",\"settleMs\":3000}\n]#" "$SPEC"
fi
PLAYWRIGHT_CORE="$(winpath "$ROOT")/.local/shots/node_modules/playwright-core" node scripts/shots.mjs "$P/screenshots" "$SPEC"
./scripts/redact.sh "$P"/logs/*.txt "$P"/logs/*.json "$P"/logs/*.log 2>/dev/null || true
echo "captured into $P"
