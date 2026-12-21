#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-local}" in
  local)
    TF_BIN=${TF_BIN:-terraform}
    if [[ -x "$HOME/bin/terraform" && "$TF_BIN" == terraform ]]; then TF_BIN="$HOME/bin/terraform"; fi
    "$TF_BIN" -chdir=infra fmt -check
    "$TF_BIN" -chdir=infra init -backend=false
    "$TF_BIN" -chdir=infra validate
    exec ./scripts/local.sh ;;
  gke) exec ./scripts/gke.sh ;;
  cleanup-local) kind delete cluster --name graph-builder-qa; docker rm -f gb-gitops-qa 2>/dev/null || true ;;
  *) echo 'Usage: ./one-click.sh [local|gke|cleanup-local]'; exit 2 ;;
esac
