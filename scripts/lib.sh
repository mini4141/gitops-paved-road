#!/usr/bin/env bash
# Shared settings. Source this file.
export MSYS_NO_PATHCONV=1
export AWS_PROFILE="gitops-paved-road-deployer"
export AWS_REGION="ap-southeast-2"
export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
winpath() { cygpath -m "$1" 2>/dev/null || echo "$1"; }  # native Windows tools need C:/ paths
export TF_IN_AUTOMATION=1
export TF_PLUGIN_CACHE_DIR="$(winpath "$HOME")/.terraform.d/plugin-cache"
tf() { terraform -chdir="$(winpath "$ROOT")/infra" "$@"; }
tfout() { tf output -raw "$1"; }
# Environment: local (kind) or cloud (EKS)
use_env() {
  GPR_ENV="$1"; export GPR_ENV
  if [ "$1" = local ]; then export KUBECONFIG="$(winpath "$ROOT")/.local/kubeconfig-local"; else export KUBECONFIG="$(winpath "$ROOT")/.local/kubeconfig-cloud"; fi
}
REPO_URL="https://github.com/mini4141/gitops-paved-road"
