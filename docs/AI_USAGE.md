# AI usage

Claude Code (an AI coding agent) wrote most of the first draft of this repository from the engineering rules in `CLAUDE.md` and the feature list in `SPECS.md`.

How the output was reviewed and tested:

- Every change ran through the same gates a human contribution would: `scripts/test-all.sh` (Go, TypeScript, Helm lint and unit tests, `terraform validate`, ansible-lint, Trivy IaC scan, gitleaks, a kind plus ArgoCD integration test) and the GitHub Actions workflow.
- The Trivy image gate blocked the agent's own first images (old Go toolchain, busybox and OpenSSL findings). The agent fixed them by upgrading the toolchain and moving to a `FROM scratch` runtime image, not by silencing the scanner. The reasons are in `docs/DECISIONS.md`.
- Infrastructure was applied from this PC against a throwaway AWS account area, checked with smoke tests on the real load balancer, then destroyed and verified with `scripts/verify-destroyed.sh`.
- Screenshots and logs under `proof/` are produced by scripts, not by hand, so they can be reproduced.
