#!/usr/bin/env bash
# Run the hardening playbook against a local Ubuntu container: check, apply, then apply again (idempotence).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
OUT="${1:-proof/phase1-local/logs}"; mkdir -p "$OUT"
docker rm -f gpr-ansible >/dev/null 2>&1 || true
docker run -d --name gpr-ansible --label project=gpr -v "$(winpath "$ROOT")/ansible:/ansible:ro" ubuntu:24.04 sleep 3600 >/dev/null
trap 'docker rm -f gpr-ansible >/dev/null 2>&1' EXIT
docker exec gpr-ansible bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible-core sudo >/dev/null'
run() { docker exec -w /ansible gpr-ansible ansible-playbook site.yml "$@"; }
{ echo "# check mode (dry run, nothing changes)"; run --check --diff; } > "$OUT/ansible-check.txt" 2>&1 || true
{ echo "# apply"; run; } > "$OUT/ansible-apply.txt" 2>&1
{ echo "# second apply (idempotence: changed=0 expected)"; run; } > "$OUT/ansible-idempotent.txt" 2>&1
cat "$OUT/ansible-apply.txt" "$OUT/ansible-idempotent.txt" > "$OUT/ansible-run.txt"
tail -4 "$OUT/ansible-apply.txt"; tail -4 "$OUT/ansible-idempotent.txt"
grep -q 'changed=0' "$OUT/ansible-idempotent.txt" && grep -q 'failed=0' "$OUT/ansible-apply.txt"
