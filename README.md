# LLM Graph Builder — GitOps deployment

Production remains Firebase Hosting + IAP-protected Cloud Run. This repo is a separate, private staging deployment; no changes to production traffic, database contents or OAuth.

## One-command local Kubernetes QA (no paid GKE)

From Cloud Shell: cd ~/llm-graph-gitops && ./one-click.sh local

This builds the real backend and tests IAP signature validation, creates Kind, installs pinned Argo CD, serves an isolated local Git repository containing only manifests, syncs the deployment and checks the health endpoint and unauthenticated/forged requests. Does not connect to Neo4j or Vertex AI. To remove that test cluster: ./one-click.sh cleanup-local. Cloud Shell is ephemeral; production must not depend on it.

## GKE private staging (requires explicit billing approval)

First set up a private, versioned GCS Terraform state bucket, Git repo, read-only Argo repository credentials, and GitHub OIDC Workload Identity Federation limited to the main branch and the CI service account with Artifact Registry Writer on the existing graph-builder repository only. Do not create service-account keys. The workflow uses variables GCP_WIF_PROVIDER and GCP_CI_SERVICE_ACCOUNT in environment gke-staging. Grant GitHub workflow contents:write only for updating the deployment manifest. For a protected branch, use an approved promotion PR rather than direct push. Never store Aura credentials or OAuth client secrets in this repository.

Terraform creates isolated GKE Autopilot, VPC, node account and read-only registry access, Secret Manager CSI add-on, narrowly scoped runtime access to existing Aura secret and Vertex. Terraform plan/apply only via explicit ALLOW_PAID_GKE=yes, ARGO_REPO_URL and TF_STATE_BUCKET, with TF_BIN pointing to the installed Terraform binary. Run ./one-click.sh gke. The cloud overlay begins at zero replicas to avoid running an unverified image; the Release private GKE staging workflow tests and publishes an immutable digest then commits the replica count and digest for Argo auto-sync. The endpoint remains ClusterIP and IAP audience is initially blank (fail closed). 

Public cutover is deliberately not automated yet: requires a dedicated DNS name, HTTPS ingress with Google IAP external OAuth, explicit backend JWT audience and matching origin, authenticated real PDF/DOCX tests and isolation tests. Preserve the existing Firebase URL and retain the old Cloud Run revision for rollback. Never replace the database. A single replica is necessary until chunked upload processing has shared durable storage. GKE cost is recurring for workloads even if the management fee is covered; review billing before provisioning.

Firebase hosting release: use the separate Publish Firebase frontend workflow after approving its environment firebase-production. Set FIREBASE_WIF_PROVIDER and FIREBASE_CI_SERVICE_ACCOUNT for the Firebase project only, with Firebase Hosting deployment permissions. This deploys the existing landing page and versioned assets without changing backend destination; disable automatic production release until public GKE cutover has been separately tested.

## GitHub Actions safety

The Graph Builder CI workflow runs isolated local Kind QA and needs no cloud credentials. The GKE staging and Firebase release workflows are intentionally disabled until their respective repository variables `ENABLE_GKE_RELEASE` or `ENABLE_FIREBASE_RELEASE` are set to `true` and scoped WIF credentials are configured. Do not enable either without an approved cloud release.
