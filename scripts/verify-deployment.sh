#!/usr/bin/env bash
set -eo pipefail

PROJECT_ID="poc-terraform-ansible"
REGION="us-central1"
CLUSTER_NAME="gke-devsecops-cluster"

echo "=== 1. Getting GKE Cluster Credentials ==="
gcloud container clusters get-credentials "${CLUSTER_NAME}" --region "${REGION}" --project "${PROJECT_ID}"

echo "=== 2. Checking Node Status ==="
kubectl get nodes -o wide

echo "=== 3. Checking Hello World Pod Status ==="
kubectl get pods -l app=hello-world-hello-world -o wide

echo "=== 4. Checking Services ==="
kubectl get svc

echo "=== 5. Testing HTTP Endpoint ==="
POD_NAME=$(kubectl get pods -l app=hello-world-hello-world -o jsonpath='{.items[0].metadata.name}')
if [ -n "$POD_NAME" ]; then
  echo "Testing health check on pod ${POD_NAME}..."
  kubectl exec "${POD_NAME}" -- wget -qO- http://localhost:8080/health
  echo ""
  echo "Testing root endpoint on pod ${POD_NAME}..."
  kubectl exec "${POD_NAME}" -- wget -qO- http://localhost:8080/
  echo ""
else
  echo "No active pod found for app=hello-world-hello-world."
fi

echo "=== 6. Checking Cloud Deploy Rollout Status ==="
gcloud deploy rollouts list --release=release-v1-0-0 --delivery-pipeline=hello-world-pipeline --region="${REGION}" --project="${PROJECT_ID}" || true

echo "=== Verification Completed Successfully ==="
