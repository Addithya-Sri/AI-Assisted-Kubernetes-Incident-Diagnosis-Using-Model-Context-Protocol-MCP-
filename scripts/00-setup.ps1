# ---------------------------------------------------------------------------
# 00-setup.ps1  —  Stand up the disposable prototype cluster and test app.
#                  (Windows / PowerShell equivalent of 00-setup.sh)
#
# Creates a throwaway `kind` cluster, deploys the nginx-demo app, and waits
# for a healthy baseline. Everything here is local and disposable.
#
# Prerequisites: docker (running), kind, kubectl.
# Usage:   powershell -ExecutionPolicy Bypass -File scripts\00-setup.ps1
# ---------------------------------------------------------------------------
$ErrorActionPreference = "Stop"

$ClusterName = "prototype"
$Context     = "kind-$ClusterName"
$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$Manifest    = Join-Path $ScriptDir "..\manifests\01-nginx-test-deployment.yaml"

Write-Host "==> [1/4] Creating disposable kind cluster '$ClusterName'..."
$existing = (kind get clusters) 2>$null
if ($existing -contains $ClusterName) {
    Write-Host "    Cluster '$ClusterName' already exists - reusing it."
} else {
    kind create cluster --name $ClusterName
}

Write-Host "==> [2/4] Selecting context '$Context'..."
kubectl config use-context $Context
kubectl get nodes

Write-Host "==> [3/4] Deploying the nginx-demo test app..."
kubectl apply -f $Manifest

Write-Host "==> [4/4] Waiting for a healthy baseline (2/2 pods Ready)..."
kubectl rollout status deployment/nginx-demo --timeout=120s
kubectl get pods -l app=nginx-demo -o wide

Write-Host @"

------------------------------------------------------------------
Baseline is live. You should see two Running pods above.

Next:
  1. Make sure mcp-k8s-go is installed and on your PATH:
       go install github.com/strowk/mcp-k8s-go@latest
  2. Open this folder in Claude Code (it reads .mcp.json automatically).
  3. Ask the baseline question (see prompts/diagnosis-prompts.md):
       "Can you check the health of my cluster and describe the
        nginx-demo deployment?"
  4. Then break something:
       powershell -File scripts\03-break-it-scenarios.ps1 A break
------------------------------------------------------------------
"@
