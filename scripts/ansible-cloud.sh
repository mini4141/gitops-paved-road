#!/usr/bin/env bash
# Run the hardening playbook on the EC2 VM through SSM Run Command (no SSH, no inbound ports): check, apply, apply again.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
OUT="${1:-proof/phase2-cloud/logs}"; mkdir -p "$OUT"
IID="$(tfout vm_instance_id)"
echo "waiting for the SSM agent on the VM"
for i in $(seq 1 60); do
  [ "$(aws ssm describe-instance-information --filters Key=InstanceIds,Values="$IID" --query 'length(InstanceInformationList)' --output text)" = 1 ] && break; sleep 10
done
BUNDLE="$(tar -C ansible -czf - . | base64 -w0)"
run() { # name, extra ansible args
  local name="$1"; shift
  local cmds
  cmds=$(printf '%s' "[\"set -e\",\"export DEBIAN_FRONTEND=noninteractive\",\"mkdir -p /opt/ansible && echo $BUNDLE | base64 -d | tar -xzf - -C /opt/ansible\",\"command -v ansible-playbook >/dev/null || (apt-get update -qq && apt-get install -y -qq ansible-core >/dev/null)\",\"cd /opt/ansible && ansible-playbook site.yml $*\"]")
  local id
  id="$(aws ssm send-command --instance-ids "$IID" --document-name AWS-RunShellScript --parameters "commands=$cmds" --timeout-seconds 900 --query Command.CommandId --output text)"
  for i in $(seq 1 90); do
    st="$(aws ssm get-command-invocation --command-id "$id" --instance-id "$IID" --query Status --output text 2>/dev/null || echo Pending)"
    case "$st" in Success|Failed|Cancelled|TimedOut) break ;; esac; sleep 10
  done
  { echo "# $name on the EC2 VM through SSM (status: $st)"; aws ssm get-command-invocation --command-id "$id" --instance-id "$IID" --query StandardOutputContent --output text; aws ssm get-command-invocation --command-id "$id" --instance-id "$IID" --query StandardErrorContent --output text | grep -v '^$' | tail -5 || true; } > "$OUT/$name.txt"
  [ "$st" = Success ] || { echo "$name: $st"; return 1; }
}
run ansible-check --check --diff || true
run ansible-apply
run ansible-idempotent
tail -3 "$OUT/ansible-apply.txt"; tail -3 "$OUT/ansible-idempotent.txt"
grep -q 'changed=0' "$OUT/ansible-idempotent.txt"
