# GitOps Paved Road

A self-service delivery platform on AWS: push a change to a service and it is tested, scanned, built, deployed by ArgoCD and visible in Grafana and Loki, with no manual step. Built as a DevOps, DevSecOps and platform engineering portfolio project.

## The problem

Application teams want to ship a service without learning Kubernetes, Terraform, CI and observability. A platform team can pave the road once: a template service, a Helm chart, an ArgoCD app-of-apps, a pipeline with security gates and dashboards that appear by default. The one behaviour this project proves end to end is: a commit becomes a running, scanned and monitored deployment.

## Architecture

```mermaid
flowchart LR
  D[Developer commit] --> P[Pipeline: test, gitleaks, build, Trivy gate, Syft SBOM]
  P -->|push image| AR[ECR]
  P -->|bump tag in Git| GR[gitops/envs]
  GR --> AC[ArgoCD app-of-apps]
  AR --> EKS
  AC --> EKS[EKS, one t3.large node]
  EKS --> AL[Alloy] --> LK[Loki]
  EKS --> PR[Prometheus]
  PR --> GF[Grafana]
  LK --> GF
  T[Terraform] --> EKS
  T --> SM[Secrets Manager]
  SM -->|IRSA| EKS
  AN[Ansible via SSM] --> VM[Hardened EC2 t3.micro]
  PO[TypeScript portal] --> AC
```

The same code runs locally on kind (with a local registry) and on EKS. Only a small per-environment values file differs, so Phase 1 proves everything before any cloud money is spent.

## Stack against requirements

| Requirement | Covered by | Proof |
|---|---|---|
| Terraform for cloud infrastructure | `infra/`: VPC, EKS, node group, ECR, S3, Secrets Manager, IRSA, EC2 | `proof/phase2-cloud/resources.txt` |
| Kubernetes, Helm, Kustomize | `charts/sample-service`, `gitops/root`, `gitops/bootstrap/argocd` | `proof/phase1-local/logs/helm-lint.txt` |
| ArgoCD GitOps, app-of-apps | `gitops/` | `proof/phase1-local/screenshots/02-argocd.png` |
| Ansible configuration management, Linux administration | `ansible/roles/hardening` (ssh, users, auditd, unattended upgrades) | `proof/phase2-cloud/logs/ansible-apply.txt` |
| CI/CD pipelines | `.github/workflows/ci.yml`, `scripts/pipeline.sh` | `proof/phase1-local/screenshots/01-pipeline.png` |
| DevSecOps: image, IaC and secret scanning, SBOM | Trivy, gitleaks, Syft | `proof/phase1-local/logs/trivy-block.txt` |
| Prometheus, Grafana, Loki | `observability/`, ServiceMonitor, dashboard ConfigMap | `proof/phase1-local/screenshots/03-grafana.png` |
| Secrets management | Secrets Manager read through IRSA | `proof/phase2-cloud/logs/secrets.txt` |
| Network policies | default deny plus one allow rule in the chart | `proof/phase1-local/logs/apps-resources.txt` |
| Platform portal, developer experience | `portal/` (TypeScript) | `proof/phase1-local/screenshots/04-portal.png` |
| Go, TypeScript, Bash | service, portal, scripts | `proof/phase1-local/tests/` |

## Key screenshots

ArgoCD with the app-of-apps, all applications Synced and Healthy:

![ArgoCD](../proof/phase1-local/screenshots/02-argocd.png)

Grafana: request rate and latency from Prometheus, service logs from Loki:

![Grafana on EKS](../proof/phase2-cloud/screenshots/03-cloud-grafana.png)

The Trivy gate blocking a deliberately vulnerable base image on a demo branch:

![Blocked pipeline](../proof/phase1-local/screenshots/05-trivy-blocked-pipeline.png)

The portal listing the deployed services:

![Portal](../proof/phase2-cloud/screenshots/04-cloud-portal.png)

The headline flow on EKS (commit, scan, build, push to ECR, tag bump, ArgoCD rollout in about two minutes) is in `proof/phase2-cloud/logs/headline-commit-to-sync.txt`.

## What was hard

- **The scanner blocked my own images.** The first build failed the Trivy gate: an old Go standard library, an old `klauspost/compress` and busybox and OpenSSL findings in the Alpine base. I upgraded the toolchain and dependencies and moved the runtime to `FROM scratch`, which has no OS packages. Silencing the gate was never an option. The reasoning is in `docs/DECISIONS.md`.
- **Making the demo failure real.** Pinning an old Alpine passed the gate because `--ignore-unfixed` ignores findings with no fix in an end-of-life distro. The demo branch uses an old Go toolchain image instead, which has fixable findings.
- **One node is not enough at t3.medium.** A t3.medium allows 17 pods and 4 GB. ArgoCD plus the observability stack does not fit, so the cluster uses one t3.large (35 pods). Alertmanager, node-exporter, Dex and notifications are switched off, and Prometheus and Loki use no persistent volumes, so no EBS volumes outlive the run.
- **Ansible without SSH.** The VM has no inbound rules. The playbook is delivered and run through SSM Run Command (check, apply, apply again) and the output is saved from the invocation.
- **Destroy order.** The Kubernetes load balancer is created by the cloud controller, outside Terraform. `scripts/destroy.sh` deletes the ArgoCD applications and the Service first and waits for the load balancer to disappear, otherwise the VPC cannot be deleted.
- **Windows host details.** Native Windows tools need `C:/` paths while Git Bash uses POSIX paths, so scripts go through one `winpath` helper. Loki with no persistence needed an explicit writable data directory because the image runs read-only.

## Approximate cloud cost

About 51 minutes of cloud time: EKS control plane, one t3.large node, one t3.micro, one classic load balancer, ECR and S3 for a few megabytes. Estimated under USD 0.50. No NAT gateway, no database, no persistent volumes. Everything is destroyed and `scripts/verify-destroyed.sh` confirms nothing billable remains.

## How to reproduce

1. Local: `scripts/dev-up.sh`, then `scripts/test-all.sh`, `scripts/demo-headline.sh local`, `scripts/capture-proof.sh phase1`, `scripts/dev-down.sh`.
2. Cloud: create an AWS profile `gitops-paved-road-deployer`, then `scripts/deploy.sh`, `scripts/capture-proof.sh phase2`, `scripts/destroy.sh`, `scripts/verify-destroyed.sh`.

Every command is a Bash script under `scripts/`. The README has the details.
