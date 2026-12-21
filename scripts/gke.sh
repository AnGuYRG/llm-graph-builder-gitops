#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "${ALLOW_PAID_GKE:-}" = yes ]] || { echo 'Billable GKE not approved; refusing to apply.'; exit 2; }
: "${ARGO_REPO_URL:?Set the authorized Git repository URL}"
: "${TF_STATE_BUCKET:?Set existing private, versioned GCS state bucket}"
# A remote state backend is required; the state bucket must already exist and be protected.
TF="${TF_BIN:-terraform}"
"$TF" -chdir=infra init -reconfigure -backend-config="bucket=$TF_STATE_BUCKET" -backend-config=prefix=graph-builder-gke
"$TF" -chdir=infra plan -var=confirm_paid_gke=true -out=deploy.tfplan
"$TF" -chdir=infra apply deploy.tfplan
P=project-d815a13d-b20d-454e-81d
R=europe-west1
gcloud container clusters get-credentials graph-builder-gitops --region "$R" --project "$P"
CTX="gke_${P}_${R}_graph-builder-gitops"
kubectl --context "$CTX" create namespace graph-builder-stage --dry-run=client -o yaml | kubectl --context "$CTX" apply -f -
./scripts/argo.sh "$CTX" "$ARGO_REPO_URL" cloud graph-builder-stage
echo 'Private staging initialized. Configure read-only Argo repo credentials and publish the verified image digest before enabling pods. Production untouched.'
