#!/usr/bin/env bash
set -euo pipefail
CONTEXT="${1:?context required}"
REPO="${2:?repo URL required}"
OVERLAY="${3:?overlay required}"
NS="${4:?namespace required}"
k=(kubectl --context "$CONTEXT")
"${k[@]}" create namespace argocd --dry-run=client -o yaml | "${k[@]}" apply -f -
"${k[@]}" apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.7/manifests/install.yaml
"${k[@]}" -n argocd rollout status deploy/argocd-repo-server --timeout=300s
"${k[@]}" -n argocd rollout status sts/argocd-application-controller --timeout=300s
# Limit this GitOps project to a single source and destination namespace.
cat <<YAML | "${k[@]}" apply -f -
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: graph-builder
  namespace: argocd
spec:
  sourceRepos: ["$REPO"]
  destinations:
    - server: https://kubernetes.default.svc
      namespace: $NS
  clusterResourceWhitelist: []
  namespaceResourceWhitelist:
    - {group: apps, kind: Deployment}
    - {group: "", kind: Service}
    - {group: "", kind: ServiceAccount}
    - {group: secrets-store.csi.x-k8s.io, kind: SecretProviderClass}
---
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: graph-builder
  namespace: argocd
spec:
  project: graph-builder
  source:
    repoURL: "$REPO"
    targetRevision: main
    path: gitops/$OVERLAY
  destination:
    server: https://kubernetes.default.svc
    namespace: $NS
  syncPolicy:
    automated: {prune: true, selfHeal: true}
YAML

kubectl --context "$CONTEXT" -n argocd annotate application graph-builder argocd.argoproj.io/refresh=hard --overwrite
