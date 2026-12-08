#!/usr/bin/env bash
# Phase 2: deploy to AWS from this PC. Terraform, image to ECR, ArgoCD bootstrap, smoke tests, headline, IRSA, Ansible on the VM.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"; use_env cloud
P2=proof/phase2-cloud; mkdir -p "$P2/logs" "$P2/tests" "$P2/screenshots" .local
aws sts get-caller-identity --query Arn --output text >/dev/null
date -u +%Y-%m-%dT%H:%M:%SZ > "$P2/logs/start-time.txt"

echo "== terraform apply"
tf init -input=false >/dev/null
tf apply -input=false -auto-approve | tee "$P2/logs/terraform-apply.txt" | tail -4

aws eks update-kubeconfig --name "$(tfout cluster_name)" --kubeconfig "$KUBECONFIG" >/dev/null
echo "== nodes"
for i in $(seq 1 60); do kubectl get nodes 2>/dev/null | grep -q ' Ready' && break; sleep 10; done
kubectl wait --for=condition=Ready node --all --timeout=300s

echo "== env values for the cloud (IRSA role) and first image"
ROLE="$(tfout irsa_role_arn)"
sed -i -E "s#^(  roleArn: ).*#\1\"$ROLE\"#" gitops/envs/cloud/sample-service.yaml
./scripts/pipeline.sh cloud

echo "== ArgoCD bootstrap"
kubectl apply -k "$(winpath "$ROOT")/gitops/bootstrap/argocd" --server-side --force-conflicts >/dev/null
kubectl -n argocd rollout status deploy/argocd-server deploy/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s
kubectl apply -k "$(winpath "$ROOT")/gitops/bootstrap/root/cloud" >/dev/null

echo "== wait for applications and the load balancer"
for i in $(seq 1 90); do
  bad="$(kubectl -n argocd get applications --no-headers 2>/dev/null | grep -vc ' Synced *Healthy' || true)"
  n="$(kubectl -n argocd get applications --no-headers 2>/dev/null | wc -l)"
  LB="$(kubectl -n apps get svc sample-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || true)"
  [ "$n" -ge 5 ] && [ "$bad" = 0 ] && [ -n "$LB" ] && curl -fsS -m 5 "http://$LB/healthz" >/dev/null 2>&1 && break; sleep 10
done
set +e
echo "== smoke tests"; bash tests/smoke-cloud.sh 2>&1 | tee "$P2/tests/smoke-cloud.log"; SMOKE=${PIPESTATUS[0]}
echo "== headline: commit to sync on EKS"; ./scripts/demo-headline.sh cloud "$P2/logs/headline-commit-to-sync.txt" >/dev/null 2>&1; HEAD=$?
echo "== IRSA secret"; ./scripts/secrets-cloud.sh "$P2/logs/secrets.txt" >/dev/null 2>&1; SEC=$?
echo "== ansible on the VM"; ./scripts/ansible-cloud.sh "$P2/logs" >/dev/null 2>&1; ANS=$?
set -e
echo "smoke=$SMOKE headline=$HEAD irsa=$SEC ansible=$ANS" | tee "$P2/logs/step-results.txt"

echo "== resources"
{
  echo "# Deployed AWS resources (account id redacted)"; echo
  echo "## Terraform state"; tf state list
  echo; echo "## EKS"; aws eks describe-cluster --name "$(tfout cluster_name)" --query 'cluster.{name:name,version:version,status:status}' --output table
  echo; echo "## Nodes"; kubectl get nodes -o wide
  echo; echo "## EC2"; aws ec2 describe-instances --filters Name=tag:Project,Values=gitops-paved-road Name=instance-state-name,Values=running --query 'Reservations[].Instances[].{id:InstanceId,type:InstanceType,state:State.Name}' --output table
  echo; echo "## ECR images"; aws ecr describe-images --repository-name gpr/sample-service --query 'imageDetails[].{tags:imageTags,pushed:imagePushedAt}' --output table
  echo; echo "## S3"; tfout artifacts_bucket
  echo; echo "## Secrets Manager"; tfout secret_name
} > "$P2/resources.txt"
kubectl get pods -A -o wide > "$P2/logs/kubectl-pods.txt"
./scripts/redact.sh "$P2"/resources.txt "$P2"/logs/*.txt "$P2"/tests/*.log
date -u +%Y-%m-%dT%H:%M:%SZ > "$P2/logs/captured-time.txt"
echo "deploy done. Next: scripts/capture-proof.sh phase2, then scripts/destroy.sh"
