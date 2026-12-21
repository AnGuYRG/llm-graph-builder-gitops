#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
NAME=graph-builder-qa
CTX=kind-$NAME
NS=graph-builder-qa
# Only this isolated kind cluster is touched. No GCP or Neo4j permissions.
if ! kind get clusters | grep -Fxq "$NAME"; then kind create cluster --name "$NAME" --wait 180s; fi
./scripts/ci.sh
TAG=qa-$(docker image inspect -f '{{.Id}}' graph-builder-gitops:local | cut -c8-19)
docker tag graph-builder-gitops:local "graph-builder-gitops:$TAG"
kind load docker-image "graph-builder-gitops:$TAG" --name "$NAME"
# Dedicated local-only repo with just Kubernetes manifests; no app source or credentials.
DIR=$(mktemp -d /tmp/gb-gitops.XXXXXX)
mkdir -p "$DIR/src/gitops"
cp -a gitops/base gitops/local "$DIR/src/gitops/"
printf '\nimages:\n  - name: graph-builder-gitops\n    newTag: %s\n' "$TAG" >> "$DIR/src/gitops/local/kustomization.yaml"
git -C "$DIR/src" init -b main -q
git -C "$DIR/src" add .
git -C "$DIR/src" -c user.name=GitOps -c user.email=gitops@local.invalid commit -qm init
git clone --bare "$DIR/src" "$DIR/graph.git"
git -C "$DIR/graph.git" update-server-info
chmod -R a+rX "$DIR"
if docker container inspect gb-gitops-qa >/dev/null 2>&1; then docker rm -f gb-gitops-qa >/dev/null; fi
docker build -f scripts/git-server.Dockerfile -t graph-builder-git-server:local scripts
docker run --rm -d --name gb-gitops-qa --network kind -v "$DIR:/repo:ro" graph-builder-git-server:local >/dev/null
IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "kind").IPAddress}}' gb-gitops-qa)
for i in $(seq 1 15); do git ls-remote "http://$IP:8000/graph.git" >/dev/null 2>&1 && break; sleep 1; done
git ls-remote "http://$IP:8000/graph.git" >/dev/null
kubectl --context "$CTX" create namespace "$NS" --dry-run=client -o yaml | kubectl --context "$CTX" apply -f -
./scripts/argo.sh "$CTX" "http://$IP:8000/graph.git" local "$NS"
for i in $(seq 1 60); do
  if kubectl --context "$CTX" -n "$NS" get deployment graph-builder >/dev/null 2>&1; then break; fi
  sleep 5
done
kubectl --context "$CTX" -n "$NS" rollout status deploy/graph-builder --timeout=300s
kubectl --context "$CTX" -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced application/graph-builder --timeout=180s
kubectl --context "$CTX" -n argocd wait --for=jsonpath='{.status.health.status}'=Healthy application/graph-builder --timeout=180s
kubectl --context "$CTX" -n argocd get application graph-builder
kubectl --context "$CTX" -n "$NS" port-forward --address 127.0.0.1 service/graph-builder 18080:8080 >/tmp/gb-port.log 2>&1 &
PF=$!
trap 'kill "$PF" 2>/dev/null || true' EXIT
for i in $(seq 1 15); do curl -fsS http://127.0.0.1:18080/health && break; sleep 1; done
[[ $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18080/) == 401 ]]
[[ $(curl -s -o /dev/null -w '%{http_code}' -H 'x-goog-authenticated-user-id: accounts.google.com:123' -H 'x-goog-iap-jwt-assertion: forged' http://127.0.0.1:18080/) == 401 ]]
echo 'PASS: Argo deployment, health and unauthorized/forged identity rejection'
