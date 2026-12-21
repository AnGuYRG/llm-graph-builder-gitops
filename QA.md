# Validation — 2026-12-21
- Terraform 1.10.5 init (backend disabled), fmt, validate: PASS. No plan applied to GCP.
- Docker build real backend image and IAP identity test (valid EC signature, forged signature, wrong subject/audience/issuer, expired or excessive TTL, no audience): PASS.
- Local Kind Kubernetes: READY. Argo CD 3.6.7 application Synced / Healthy.
- Application Deployment 1/1 ready; health endpoint HTTP 200. Anonymous and forged identity HTTP 401.
- Drift check: changed staging Deployment replica count to zero; Argo restored 1/1.
- Cloud overlay rendered; digest promotion validated using synthetic digest, no image published.
- Firebase frontend hosting config verified; live homepage HTTP 200 and Cloud Run graph-builder-00024-qih remained at 100% traffic.
- Local Git smart HTTP initial implementation corrected after Argo failed to read refs; final full one-click command passed after automatic refresh was added.
- No live GKE provisioning, secret access, real user data, real LLM or database call during this test. No remote GitHub Actions run or public GKE cutover.
