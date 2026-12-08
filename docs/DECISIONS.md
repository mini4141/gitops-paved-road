# Decisions
- 2026-12-08: Go 1.27, Node 24, Terraform 1.17, kind 0.33, helm 4.3, trivy 0.76 already on host; gitleaks, syft, ansible, argocd CLI run as containers (no host install, keeps disk clean).
- 2026-12-08: Go 1.27 toolchain and alpine 3.23 base (not Go 1.23): the Trivy gate blocked the first build on stdlib, busybox and klauspost/compress CVEs; dependencies updated.
- 2026-12-08: runtime image is FROM scratch (no OS packages); the alpine runtime had 7 fixable HIGH findings (busybox, openssl) that the Trivy gate blocked.
- 2026-12-08: the cloud env values hold the ECR repository and IRSA role (AWS account id) while deployed; reset to a placeholder after destroy. The id remains in Git history of the public repo; account ids are not credentials, logs and screenshots are redacted.
- 2026-12-08: EKS node is a t3.large, not a t3.medium: t3.medium allows 17 pods and 4 GB, too little for ArgoCD plus Prometheus, Grafana, Loki and Alloy.
- 2026-12-08: CI pushes no image and holds no cloud credentials (CLAUDE.md section 4); scripts/pipeline.sh runs the same gates plus push and tag bump from this PC. Ansible runs through SSM Run Command because the VM allows no SSH. Helm unit tests run from the helm-unittest container because installing an unsigned plugin on the host was not wanted.
- 2026-12-08: gitleaks, Syft, ansible-lint, helm-unittest, Playwright (host Chrome via playwright-core) and the Ansible runtime (Ubuntu container) are run as containers or temporary node_modules, nothing installed on the host.
