#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# 99-teardown.sh  —  Delete the disposable prototype cluster.
#
# Full cleanup when you are done. Because the cluster is a throwaway `kind`
# cluster, this removes everything the prototype ever touched.
#
# Usage:   bash scripts/99-teardown.sh
# ---------------------------------------------------------------------------
set -euo pipefail

CLUSTER_NAME="prototype"

echo "==> Deleting kind cluster '${CLUSTER_NAME}'..."
kind delete cluster --name "${CLUSTER_NAME}"
echo "==> Done. Nothing from the prototype remains."
