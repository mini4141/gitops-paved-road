# PROGRESS

## Baseline (operation 4, 2026-12-08)
- Free on C: 49.55 GB; docker_data.vhdx 7.86 GB
- Docker images 3 (pgvector/pgvector:pg17, alpine/ollama:0.33.2, timescaledb), containers 3, volumes 10, networks bridge/host/kind/none/casebook_default/roblox-trend-analytics_default
- kind clusters: none
- Caches at baseline: ~/.terraform.d 1.5 GB (aws 5.100.0, 6.74.0), ~/.cache 372 MB, ~/.kube 89 MB, pip 147 MB
- Compose/label name for this project: `gpr`; kind cluster `gpr`

## Phase 0 scaffold
- [x] layout, README, PROGRESS, DECISIONS, .gitignore, .gitattributes, .env.example, CI

## Coverage matrix (SPECS §2)
- [x] Terraform (validated, applied in phase 2)  - [x] Kubernetes/Helm  - [x] ArgoCD  - [x] Ansible  - [x] CI/CD
- [x] Trivy/gitleaks/Syft  - [x] Prometheus/Grafana/Loki  - [x] Secrets Manager/IRSA (cloud)
- [x] Linux admin  - [x] Portal

## Phase 1 local
- [x] tests/ reports (9 layers green, junit.xml)  - [x] logs  - [x] screenshots 01-05
- CI green on main (run after commit with helm unittest fix)

## Phase 2 cloud
- [x] cloud screenshots 01-04  - [x] logs, resources.txt, smoke test, IRSA, Ansible on the VM
- Window 2026-12-08 06:15:53Z to 07:06:51Z (51 min), cost estimate under USD 0.50

## Phase 3 destroy
- [x] destroy.sh (31 resources), verify-destroyed.sh exit 0 (output in proof/phase3-destroy/)

## Phase 4 write-up
- [x] docs/PORTFOLIO.md, README.md, proof/README.md, docs/AI_USAGE.md

## Disk check
- Cleanup done: kind cluster, registry, every image/volume/build cache this project made, node_modules, dist, .terraform, state, .local, npm and kube cache growth.
- Docker objects equal baseline (3 images, 3 containers, 10 volumes).
- Free space after cleanup 40.54 GB vs baseline 49.55 GB: docker_data.vhdx grew from 7.86 to 18.97 GB and needs compaction (see OPS-LOG).
