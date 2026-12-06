# SPECS.md: GitOps Paved Road

## 1. Summary

Platform engineers publish a template, and application teams use it. A commit builds an image, scans it, pushes it to Artifact Registry and ArgoCD syncs the Helm release to GKE. Prometheus, Grafana and Loki show it. An Ansible playbook hardens a VM, and a portal lists services.

**Demo story:**
1. Create the cluster with Terraform and bootstrap ArgoCD.
2. Push a change to the sample service; watch scan, build and sync.
3. Push the vulnerable branch and show Trivy blocking it.
4. Open Grafana for the new service and Loki for its logs.
5. Run the Ansible playbook on the VM and show the audit result.

## 2. Requirement coverage matrix

Each row is a requirement found in the mapped jobs, in generic words (no company names). `Covered by` points to code or config. `Proof` points to a file in `proof/`.

| Requirement | Covered by | Proof |
|---|---|---|
| Terraform for cloud infrastructure | `infra/` | `phase2-cloud/resources.txt` |
| Kubernetes, Helm | `charts/` | `logs/helm-lint.txt` |
| ArgoCD GitOps | `gitops/` | `screenshots/02-argocd.png` |
| Ansible configuration management | `ansible/` | `logs/ansible-apply.txt` |
| CI/CD pipelines | `.github/workflows` | `screenshots/01-pipeline.png` |
| DevSecOps scanning (SAST, image, secrets, IaC) | Trivy, gitleaks, Syft | `logs/trivy-block.txt` |
| Prometheus, Grafana, Loki | `observability/` | `screenshots/03-grafana.png` |
| Secrets management | Secret Manager, Workload Identity | `logs/secrets.txt` |
| Linux administration | `ansible/roles/hardening` | `logs/ansible-apply.txt` |
| Platform portal / developer experience | `portal/` | `screenshots/04-portal.png` |

Mapped jobs (internal, kept out of the repo): 38, 39, 41, 43, 44, 37. Headline items: Terraform + Kubernetes + Helm + ArgoCD, Ansible, DevSecOps scans, Prometheus/Grafana, GCP.

## 3. Architecture

```mermaid
flowchart LR
  D[Developer commit] --> GH[GitHub Actions]
  GH -->|scan, build| AR[Artifact Registry]
  GH -->|bump tag| GR[GitOps repo path]
  AR --> AC[ArgoCD]
  GR --> AC
  AC --> GKE[GKE]
  GKE --> PR[Prometheus, Loki]
  PR --> GF[Grafana]
  T[Terraform] --> GKE
  AN[Ansible] --> VM[Hardened VM]
```

## 4. Repository layout

```
apps/sample-service/   Go template service
charts/                Helm chart
gitops/                ArgoCD app-of-apps
ansible/               playbooks and roles
observability/         Prometheus, Grafana, Loki values
portal/                TypeScript service list
infra/                 Terraform
scripts/  docs/  tests/  proof/
```

## 5. Features (end-to-end)

### F1: Paved-road pipeline
- Workflow: test, gitleaks, build, Trivy, SBOM, push, update image tag.
- **Accept:** A commit produces a new tag in the registry.

### F2: GitOps deployment
- ArgoCD app-of-apps syncs the chart to GKE.
- **Accept:** ArgoCD shows `Synced` and `Healthy`.

### F3: Security gates
- Trivy and gitleaks fail on the demo branch.
- **Accept:** The blocked run is saved.

### F4: Observability
- kube-prometheus-stack, Loki; a Grafana dashboard per service.
- **Accept:** Dashboard shows request rate.

### F5: VM hardening
- Ansible role for ssh, users, auditd, updates.
- **Accept:** Apply output shows changed tasks, then idempotent run shows none.

### F6: Portal
- TypeScript page listing ArgoCD applications.
- **Accept:** The page lists the sample service.

## 6. Data model

- No database. State lives in Git, ArgoCD and the cluster.

## 7. Interfaces

- **HTTP:** sample service `/healthz`, `/hello`; portal `/api/apps`.
- **Git:** `gitops/` folder drives ArgoCD.

## 8. Test plan

| Layer | Test |
|---|---|
| static | helm lint, terraform validate, ansible-lint |
| security | Trivy, gitleaks |
| integration | kind cluster with ArgoCD syncs the chart |
| smoke (cloud) | GET the sample service through the load balancer |

## 9. Phase 1: Local

kind runs ArgoCD, Prometheus, Grafana, Loki and the sample service. Ansible runs against a local container.

- [ ] `tests/`: test reports for every layer in §8
- [ ] `logs/`: output of the headline check and each requirement log named in §2
- [ ] `screenshots/01-...png` onward: one per screenshot named in §2, named NN-what-it-shows

## 10. Phase 2: Cloud (GCP)

| Local | GCP |
|---|---|
| kind | GKE Autopilot |
| local registry | Artifact Registry |
| local container | Compute Engine VM |
| local secrets file | Secret Manager |
| local volumes | Persistent Disk and Cloud Storage |

`scripts/deploy.sh`:
1. `terraform apply` in `infra/`
2. bootstrap ArgoCD and the app-of-apps
3. push the sample image and sync
4. run Ansible on the VM and curl the service

- [ ] `screenshots/01-cloud-....png` for the headline behaviour on the cloud
- [ ] `logs/` smoke output, `resources.txt`

## 11. Phase 3: Destroy

Run `scripts/destroy.sh` (delete ArgoCD apps and LoadBalancer services, empty buckets and registries, then `terraform destroy`). `verify-destroyed.sh` checks for no GKE clusters, forwarding rules, disks, VMs, buckets and Artifact Registry repos.

## 12. Out of scope

Multi-cluster, service mesh, policy engines beyond one example, real teams and RBAC.
