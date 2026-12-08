#!/usr/bin/env bash
# IRSA proof: a pod with the sample-service service account reads the Secrets Manager secret. Prints a hash, never the value.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"; use_env cloud
OUT="${1:-proof/phase2-cloud/logs/secrets.txt}"
SECRET="$(tfout secret_name)"
kubectl -n apps delete pod secret-reader --ignore-not-found >/dev/null
kubectl -n apps run secret-reader --image=public.ecr.aws/aws-cli/aws-cli:2.27.50 --restart=Never --overrides="{\"spec\":{\"serviceAccountName\":\"sample-service\",\"containers\":[{\"name\":\"secret-reader\",\"image\":\"public.ecr.aws/aws-cli/aws-cli:2.27.50\",\"command\":[\"sh\",\"-c\",\"aws sts get-caller-identity --query Arn --output text; aws secretsmanager get-secret-value --secret-id $SECRET --query SecretString --output text | tr -d '\\\\r\\\\n' | sha256sum | cut -c1-16\"],\"env\":[{\"name\":\"AWS_REGION\",\"value\":\"$AWS_REGION\"}]}]}}" >/dev/null
for i in $(seq 1 60); do p="$(kubectl -n apps get pod secret-reader -o jsonpath='{.status.phase}')"; [ "$p" = Succeeded ] || [ "$p" = Failed ] && break; sleep 4; done
{
  echo "# pod 'secret-reader' (service account sample-service, no static keys) reading Secrets Manager through IRSA"
  echo "pod phase: $p"
  kubectl -n apps logs secret-reader
  echo "hash of the value read from the PC with the deployer profile (must match):"
  aws secretsmanager get-secret-value --secret-id "$SECRET" --query SecretString --output text | tr -d '\r\n' | sha256sum | cut -c1-16
} | tee "$OUT"
kubectl -n apps delete pod secret-reader >/dev/null
[ "$p" = Succeeded ]
