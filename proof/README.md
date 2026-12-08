# Proof index

Each line is one artifact and what it shows. Everything is produced by scripts (`scripts/capture-proof.sh`, `scripts/test-all.sh`, `scripts/deploy.sh`, `scripts/destroy.sh`). Account ids and the deployer IP are redacted.

## Phase 1, local (kind, ArgoCD, Prometheus, Grafana, Loki)

| Artifact | Shows |
|---|---|
| `phase1-local/screenshots/01-pipeline.png` | Green GitHub Actions run on `main`: tests, gitleaks, Trivy, SBOM |
| `phase1-local/screenshots/02-argocd.png` | ArgoCD with the app-of-apps: 5 applications Synced and Healthy |
| `phase1-local/screenshots/02b-argocd-sample-service.png` | The sample service resource tree: Deployment, Service, ServiceMonitor, NetworkPolicies, dashboard |
| `phase1-local/screenshots/03-grafana.png` | Grafana dashboard with request rate and p95 latency from Prometheus and the service logs from Loki |
| `phase1-local/screenshots/04-portal.png` | The TypeScript portal listing the ArgoCD applications and the deployed image tag |
| `phase1-local/screenshots/05-trivy-blocked-pipeline.png` | The demo branch with a vulnerable base image failing the Trivy gate in CI |
| `phase1-local/logs/headline-commit-to-sync.txt` | Commit to scan, build, push, tag bump and ArgoCD rollout of the new tag |
| `phase1-local/logs/trivy-block.txt` | The Trivy gate blocking the vulnerable image (27 findings, 2 CRITICAL), pipeline exit 1 |
| `phase1-local/logs/pipeline-local.log`, `sbom.cdx.json` | Full pipeline output and the CycloneDX SBOM from Syft |
| `phase1-local/logs/ansible-check.txt`, `ansible-apply.txt`, `ansible-idempotent.txt` | Hardening role in check mode, applied (changed tasks), then applied again (changed=0) |
| `phase1-local/logs/helm-lint.txt` | Helm lint of the chart, the app-of-apps and the Kustomize render |
| `phase1-local/logs/secrets.txt` | Local stand-in for Secrets Manager: a pod reads a Kubernetes Secret, hash matches |
| `phase1-local/logs/prometheus-request-rate.json`, `loki-query.json` | Real request rate and real log lines from the running service |
| `phase1-local/logs/argocd-and-pods.txt`, `apps-resources.txt`, `portal-api-apps.json` | Applications, pods, network policies and the portal API output |
| `phase1-local/tests/*.log`, `junit.xml` | The 9 test layers, all passing |

## Phase 2, cloud (AWS, about 51 minutes)

| Artifact | Shows |
|---|---|
| `phase2-cloud/screenshots/01-cloud-pipeline.png` | CI run for the cloud deploy commit |
| `phase2-cloud/screenshots/02-cloud-argocd.png`, `02b-cloud-argocd-sample-service.png` | ArgoCD on EKS, all applications Synced and Healthy |
| `phase2-cloud/screenshots/03-cloud-grafana.png` | Grafana on EKS: request rate, latency, Loki logs |
| `phase2-cloud/screenshots/04-cloud-portal.png` | Portal on EKS, image from ECR (account id masked) |
| `phase2-cloud/tests/smoke-cloud.log` | Smoke test through the AWS load balancer, then all applications Synced and Healthy |
| `phase2-cloud/logs/headline-commit-to-sync.txt` | The headline flow on EKS with the image pushed to ECR (about 2 minutes) |
| `phase2-cloud/logs/secrets.txt` | A pod using IRSA reads the Secrets Manager secret, hash equals the one read from the PC |
| `phase2-cloud/logs/ansible-*.txt` | The hardening playbook on the EC2 VM through SSM: check, apply, idempotent run |
| `phase2-cloud/resources.txt` | Terraform state list, EKS, nodes, EC2, ECR images |
| `phase2-cloud/logs/terraform-apply.txt`, `pipeline-cloud.log`, `kubectl-pods.txt` | Apply output, cloud pipeline run, pods |

## Phase 3, destroy

| Artifact | Shows |
|---|---|
| `phase3-destroy/destroy.log` | `terraform destroy`: 31 resources destroyed |
| `phase3-destroy/verify-destroyed.txt` | Direct checks for EKS, load balancers, EBS, EC2, NAT, VPC, ECR, S3, log groups, IAM, secrets: nothing billable remains |
