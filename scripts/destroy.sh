#!/usr/bin/env bash
# Phase 3: remove everything. Safe to re-run.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"; use_env cloud
P3=proof/phase3-destroy; mkdir -p "$P3"
date -u +%Y-%m-%dT%H:%M:%SZ > "$P3/destroy-started.txt"
tf init -input=false >/dev/null 2>&1 || true
if tf state list 2>/dev/null | grep -q aws_eks_cluster; then
  VPC="$(tfout vpc_id 2>/dev/null || true)"
  aws eks update-kubeconfig --name "$(tfout cluster_name 2>/dev/null)" --kubeconfig "$KUBECONFIG" >/dev/null 2>&1 || true
  echo "== remove ArgoCD apps and LoadBalancer services (this deletes the load balancer)"
  kubectl -n argocd patch application root --type merge -p '{"metadata":{"finalizers":null}}' >/dev/null 2>&1 || true
  kubectl -n argocd delete applications --all --wait=false >/dev/null 2>&1 || true
  kubectl delete svc --all-namespaces -l app.kubernetes.io/name=sample-service --wait=false >/dev/null 2>&1 || true
  kubectl -n apps delete svc sample-service --ignore-not-found --wait=false >/dev/null 2>&1 || true
  for i in $(seq 1 36); do
    n="$(aws elb describe-load-balancers --query "length(LoadBalancerDescriptions[?VPCId=='$VPC'])" --output text 2>/dev/null || echo 0)"
    [ "$n" = "0" ] && break; sleep 10
  done
  BUCKET="$(tfout artifacts_bucket 2>/dev/null || true)"
  [ -n "$BUCKET" ] && aws s3 rm "s3://$BUCKET" --recursive >/dev/null 2>&1 || true
  REPO="$(tfout ecr_repository 2>/dev/null || true)"
  [ -n "$REPO" ] && aws ecr batch-delete-image --repository-name gpr/sample-service --image-ids "$(aws ecr list-images --repository-name gpr/sample-service --query 'imageIds[*]' --output json 2>/dev/null)" >/dev/null 2>&1 || true
  # security groups the cloud controller created for the load balancer would block the VPC delete
  for sg in $(aws ec2 describe-security-groups --filters Name=vpc-id,Values="$VPC" --query "SecurityGroups[?starts_with(GroupName,'k8s-elb-')].GroupId" --output text 2>/dev/null); do aws ec2 delete-security-group --group-id "$sg" >/dev/null 2>&1 || true; done
fi
echo "== terraform destroy"
tf destroy -input=false -auto-approve || { echo "retry after 60s"; sleep 60; tf destroy -input=false -auto-approve; }
rc=$?
docker logout "$(aws sts get-caller-identity --query Account --output text 2>/dev/null).dkr.ecr.$AWS_REGION.amazonaws.com" >/dev/null 2>&1 || true
date -u +%Y-%m-%dT%H:%M:%SZ > "$P3/destroy-finished.txt"
exit $rc
