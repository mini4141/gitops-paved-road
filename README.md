# GitOps Paved Road

[![ci](https://github.com/mini4141/gitops-paved-road/actions/workflows/ci.yml/badge.svg)](https://github.com/mini4141/gitops-paved-road/actions/workflows/ci.yml)

A self-service GitOps platform on EKS. A developer commits to a small Go service. The pipeline tests it, scans for secrets, builds it, gates it with Trivy, writes an SBOM with Syft, pushes it to ECR and bumps the image tag in Git. ArgoCD syncs the Helm release, and Prometheus, Grafana and Loki show it. Terraform builds the cluster, Ansible hardens a VM, and a small TypeScript portal lists the deployed services.

Full write-up: [docs/PORTFOLIO.md](docs/PORTFOLIO.md). Evidence: [proof/README.md](proof/README.md).

```mermaid
flowchart LR
  D[Developer commit] --> P[Pipeline: test, gitleaks, build, Trivy, Syft]
  P -->|push image| AR[ECR or local registry]
  P -->|bump tag in Git| GR[gitops/envs]
  GR --> AC[ArgoCD app-of-apps]
  AR --> EKS
  AC --> EKS[EKS or kind]
  EKS --> PR[Prometheus, Loki via Alloy]
  PR --> GF[Grafana]
  T[Terraform] --> EKS
  AN[Ansible via SSM] --> VM[Hardened EC2 VM]
  PO[Portal] --> AC
```

## Layout

| Path | What |
|---|---|
| `apps/sample-service/` | Go template service (`/healthz`, `/hello`, `/metrics`), `FROM scratch` image |
| `charts/sample-service/` | Helm chart: Deployment, Service, ServiceMonitor, NetworkPolicy, Grafana dashboard, IRSA service account |
| `gitops/` | ArgoCD app-of-apps (Helm), per-environment values, Kustomize bootstrap |
| `observability/` | kube-prometheus-stack, Loki and Alloy values |
| `infra/` | Terraform: VPC, EKS, ECR, S3, Secrets Manager, IRSA, EC2 |
| `ansible/` | `hardening` role: ssh, users, auditd, unattended upgrades |
| `portal/` | TypeScript page listing ArgoCD applications |
| `scripts/` `tests/` | one command per job |

## Quickstart (local, kind)

Needs Docker Desktop, kind, kubectl, Helm, Terraform, Node 20+ and Trivy. Run from Git Bash.

```bash
scripts/dev-up.sh        # kind + local registry + ArgoCD + app-of-apps (about 15 minutes the first time)
scripts/test-all.sh      # every test layer, reports in proof/phase1-local/tests
scripts/demo-headline.sh local   # commit, pipeline, ArgoCD rollout
scripts/capture-proof.sh phase1  # logs and screenshots
scripts/dev-down.sh      # remove everything dev-up created
```

## Deploy to AWS and destroy

Needs an AWS profile `gitops-paved-road-deployer` (PowerUserAccess plus IAMFullAccess), region `ap-southeast-2`. Deployment runs from this PC. GitHub Actions only builds and tests and never holds cloud credentials.

```bash
scripts/deploy.sh                 # terraform apply, image to ECR, ArgoCD, smoke tests, IRSA, Ansible
scripts/capture-proof.sh phase2
scripts/destroy.sh                # removes ArgoCD apps and the load balancer first, then terraform destroy
scripts/verify-destroyed.sh       # exits non-zero if anything billable is left
```

Before deploying, set the ECR repository and role in `gitops/envs/cloud/sample-service.yaml` (the deploy script does this).
