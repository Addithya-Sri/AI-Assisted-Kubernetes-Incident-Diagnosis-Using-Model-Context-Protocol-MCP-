#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# 00-setup.sh  —  Stand up the disposable prototype cluster and test app.
#
# Creates a throwaway `kind` cluster, deploys the nginx-demo app, and waits
# for a healthy baseline. Everything here is local and disposable: nothing
# this script touches can affect anything real.
#
# Prerequisites (see README "Prerequisites"):
#   - docker (running)
#   - kind        https://kind.sigs.k8s.io/
#   - kubectl
#
# Usage:   bash scripts/00-setup.sh
# ---------------------------------------------------------------------------
set -euo pipefail

CLUSTER_NAME="prototype"
CONTEXT="kind-${CLUSTER_NAME}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="${SCRIPT_DIR}/../manifests/01-nginx-test-deployment.yaml"

echo "==> [1/4] Creating disposable kind cluster '${CLUSTER_NAME}'..."
if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  echo "    Cluster '${CLUSTER_NAME}' already exists — reusing it."
else
  kind create cluster --name "${CLUSTER_NAME}"
fi

echo "==> [2/4] Selecting context '${CONTEXT}'..."
kubectl config use-context "${CONTEXT}"
kubectl get nodes

echo "==> [3/4] Deploying the nginx-demo test app..."
kubectl apply -f "${MANIFEST}"

echo "==> [4/4] Waiting for a healthy baseline (2/2 pods Ready)..."
kubectl rollout status deployment/nginx-demo --timeout=120s
kubectl get pods -l app=nginx-demo -o wide

cat <<'EOF'

------------------------------------------------------------------
Baseline is live. You should see two Running pods above.

Next:
  1. Make sure mcp-k8s-go is installed and on your PATH:
       go install github.com/strowk/mcp-k8s-go@latest
  2. Open this folder in Claude Code (it reads .mcp.json automatically).
  3. Ask the baseline question (see prompts/diagnosis-prompts.md):
       "Can you check the health of my cluster and describe the
        nginx-demo deployment?"
  4. Then break something:  bash scripts/03-break-it-scenarios.sh A break
------------------------------------------------------------------
EOF
