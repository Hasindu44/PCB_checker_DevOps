#!/usr/bin/env bash
# Deploys the app to the Kubernetes cluster kubectl is pointed at (Linux version of deploy.ps1).
# Used by Jenkins, and you can run it by hand:
#   export POSTGRES_PASSWORD=... JWT_SECRET=...
#   bash k8s/deploy.sh <image tag>
set -euo pipefail

TAG="${1:?Usage: deploy.sh <image tag>}"
NAMESPACE=circuitguard
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

: "${POSTGRES_PASSWORD:?Set the POSTGRES_PASSWORD environment variable before deploying.}"
: "${JWT_SECRET:?Set the JWT_SECRET environment variable before deploying.}"

# 1. Namespace (a separate area of the cluster for this app).
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

# 2. Secrets, created from environment variables so they never live in git.
kubectl create secret generic circuitguard-secrets --namespace "$NAMESPACE" \
  --from-literal=POSTGRES_PASSWORD="$POSTGRES_PASSWORD" \
  --from-literal=JWT_SECRET="$JWT_SECRET" \
  --from-literal=DATABASE_URL="postgresql://circuitguard:${POSTGRES_PASSWORD}@database:5432/circuitguard" \
  --dry-run=client -o yaml | kubectl apply -f -

# 3. Every manifest in this folder, with IMAGE_TAG replaced by the real tag.
for manifest in "$SCRIPT_DIR"/*.yaml; do
  sed "s/IMAGE_TAG/${TAG}/g" "$manifest" | kubectl apply -f -
done

# 4. Wait until the new versions are running (fails the build if they crash).
for deployment in drc-engine backend frontend; do
  kubectl rollout status "deployment/$deployment" --namespace "$NAMESPACE" --timeout=600s
done

kubectl get service frontend --namespace "$NAMESPACE"
