# PROGRESS

## Baseline (operation 4, 2026-12-08)
- Free on C: 49.55 GB; docker_data.vhdx 7.86 GB
- Docker images 3 (pgvector/pgvector:pg17, alpine/ollama:0.33.2, timescaledb), containers 3, volumes 10, networks bridge/host/kind/none/casebook_default/roblox-trend-analytics_default
- kind clusters: none
- Caches at baseline: ~/.terraform.d 1.5 GB (aws 5.100.0, 6.74.0), ~/.cache 372 MB, ~/.kube 89 MB, pip 147 MB
- Compose/label name for this project: `gpr`; kind cluster `gpr`

## Phase 0 scaffold
- [ ] layout, README, PROGRESS, DECISIONS, .gitignore, .gitattributes, .env.example, CI

## Coverage matrix (SPECS §2)
- [ ] Terraform  - [ ] Kubernetes/Helm  - [ ] ArgoCD  - [ ] Ansible  - [ ] CI/CD
- [ ] Trivy/gitleaks/Syft  - [ ] Prometheus/Grafana/Loki  - [ ] Secrets Manager/IRSA
- [ ] Linux admin  - [ ] Portal

## Phase 1 local
- [ ] tests/ reports  - [ ] logs  - [ ] screenshots 01-04

## Phase 2 cloud
- [ ] cloud screenshots  - [ ] logs, resources.txt

## Phase 3 destroy
- [ ] destroy.sh, verify-destroyed.sh exit 0

## Phase 4 write-up
- [ ] docs/PORTFOLIO.md, README.md, proof/README.md
