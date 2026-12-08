#!/usr/bin/env bash
# Phase 3 check: nothing billable tagged for this project may remain. Exits 1 if something does.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
OUT="${1:-proof/phase3-destroy/verify-destroyed.txt}"
mkdir -p "$(dirname "$OUT")"
fail=0
check() { # name, command output (empty = clean)
  local name="$1" out="$2"
  if [ -z "$out" ] || [ "$out" = "None" ]; then echo "OK    $name"; else echo "FOUND $name: $out"; fail=1; fi
}
{
  echo "verify-destroyed $(date -u +%Y-%m-%dT%H:%M:%SZ) region $AWS_REGION"
  check "EKS clusters" "$(aws eks list-clusters --query 'clusters[?starts_with(@,`gpr-`)]' --output text)"
  check "classic load balancers" "$(aws elb describe-load-balancers --query 'LoadBalancerDescriptions[].LoadBalancerName' --output text)"
  check "ALB/NLB load balancers" "$(aws elbv2 describe-load-balancers --query 'LoadBalancers[].LoadBalancerName' --output text)"
  check "EBS volumes (tagged)" "$(aws ec2 describe-volumes --filters Name=tag:Project,Values=gitops-paved-road --query 'Volumes[].VolumeId' --output text)"
  check "EC2 instances (tagged, not terminated)" "$(aws ec2 describe-instances --filters Name=tag:Project,Values=gitops-paved-road Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId' --output text)"
  check "NAT gateways" "$(aws ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query 'NatGateways[].NatGatewayId' --output text)"
  check "VPCs (tagged)" "$(aws ec2 describe-vpcs --filters Name=tag:Project,Values=gitops-paved-road --query 'Vpcs[].VpcId' --output text)"
  check "ECR repositories" "$(aws ecr describe-repositories --query 'repositories[?starts_with(repositoryName,`gpr/`)].repositoryName' --output text)"
  check "S3 buckets" "$(aws s3api list-buckets --query 'Buckets[?starts_with(Name,`gpr-artifacts-`)].Name' --output text)"
  check "CloudWatch log groups" "$(aws logs describe-log-groups --log-group-name-prefix /aws/eks/gpr- --query 'logGroups[].logGroupName' --output text)"
  check "IAM roles" "$(aws iam list-roles --query 'Roles[?starts_with(RoleName,`gpr-`)].RoleName' --output text)"
  check "Secrets Manager secrets" "$(aws secretsmanager list-secrets --query 'SecretList[?starts_with(Name,`gpr/`)].Name' --output text)"
  check "EKS OIDC providers" "$(aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[].Arn' --output text | tr '	' '
' | while read -r a; do [ -n "$a" ] && aws iam get-open-id-connect-provider --open-id-connect-provider-arn "$a" --query 'Tags[?Key==`Project`&&Value==`gitops-paved-road`].Value' --output text | grep -q . && echo "$a"; done)"
  check "Instance profiles" "$(aws iam list-instance-profiles --query 'InstanceProfiles[?starts_with(InstanceProfileName,`gpr-`)].InstanceProfileName' --output text)"
  check "Security groups (tagged)" "$(aws ec2 describe-security-groups --filters Name=tag:Project,Values=gitops-paved-road --query 'SecurityGroups[].GroupId' --output text)"
  echo "-- tagging API (index can lag a few minutes; the direct checks above decide):"
  aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=gitops-paved-road --query 'ResourceTagMappingList[].ResourceARN' --output text | tr '\t' '\n' | sed 's/^/   tagged: /'
  [ "$fail" = 0 ] && echo "RESULT: nothing billable remains" || echo "RESULT: resources remain"
} 2>&1 | tee "$OUT"
./scripts/redact.sh "$OUT"
exit $fail
