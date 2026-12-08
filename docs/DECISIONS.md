# Decisions
- 2026-12-08: Go 1.27, Node 24, Terraform 1.17, kind 0.33, helm 4.3, trivy 0.76 already on host; gitleaks, syft, ansible, argocd CLI run as containers (no host install, keeps disk clean).
- 2026-12-08: Go 1.27 toolchain and alpine 3.23 base (not Go 1.23): the Trivy gate blocked the first build on stdlib, busybox and klauspost/compress CVEs; dependencies updated.
- 2026-12-08: runtime image is FROM scratch (no OS packages); the alpine runtime had 7 fixable HIGH findings (busybox, openssl) that the Trivy gate blocked.
