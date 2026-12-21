#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
IMAGE="${1:-graph-builder-gitops:local}"
python3 -m py_compile app/*.py tests/*.py
kubectl kustomize gitops/local >/dev/null
kubectl kustomize gitops/cloud >/dev/null
docker build -t "$IMAGE" .
docker run --rm --entrypoint python -e PYTHONPATH=/code -v "$PWD/tests:/tests:ro" "$IMAGE" /tests/test_iap.py
