# ---------------------------------------------------------------------------
# 00-setup.ps1  —  Stand up the disposable prototype cluster and test app.
#                  (Windows / PowerShell equivalent of 00-setup.sh)
#
# Creates a throwaway `kind` cluster, deploys the nginx-demo app, and waits
# for a healthy baseline. Everything here is local and disposable.
#
# Note on error handling: we deliberately do NOT use
# `$ErrorActionPreference = "Stop"` here. Native tools (kind, kubectl) write
# normal progress/info to stderr, and under Windows PowerShell 5.1 "Stop"
# would turn those harmless stderr lines into fatal errors. Instead we check
# the real signal — the process exit code in $LASTEXITCODE.
#
# Prerequisites: docker (running), kind, kubectl.
# Usage:   powershell -ExecutionPolicy Bypass -File scripts\00-setup.ps1
# ---------------------------------------------------------------------------

param(
    # Kubernetes node image. Default is pinned to a cgroup-v1-compatible
    # version: kind's newest default image (v1.36.x) fails to start the
    # control plane on Docker engines still using cgroup v1 (common on
    # Docker Desktop + WSL2). v1.30.4 starts cleanly on cgroup v1 or v2.
    # If your Docker uses cgroup v2 you can pass a newer image here.
    [string]$NodeImage = "kindest/node:v1.30.4"
)

$ClusterName = "prototype"
$Context     = "kind-$ClusterName"
$ScriptDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$Manifest    = Join-Path $ScriptDir "..\manifests\01-nginx-test-deployment.yaml"

function Assert-LastExit {
    param([string]$What)
    if ($LASTEXITCODE -ne 0) {
        Write-Error "$What failed (exit code $LASTEXITCODE)."
        exit 1
    }
}

Write-Host "==> [1/4] Creating disposable kind cluster '$ClusterName'..."
# Capture existing clusters as text; stderr (e.g. "No kind clusters found.")
# is sent to $null so it doesn't pollute the result.
$existing = (kind get clusters 2>$null | Out-String)
if ($existing -match "(?m)^\s*$([regex]::Escape($ClusterName))\s*$") {
    Write-Host "    Cluster '$ClusterName' already exists - reusing it."
} else {
    Write-Host "    Using node image: $NodeImage"
    kind create cluster --name $ClusterName --image $NodeImage
    Assert-LastExit "kind create cluster"
}

Write-Host "==> [2/4] Selecting context '$Context'..."
kubectl config use-context $Context
Assert-LastExit "kubectl config use-context"
kubectl get nodes
Assert-LastExit "kubectl get nodes"

Write-Host "==> [3/4] Deploying the nginx-demo test app..."
kubectl apply -f $Manifest
Assert-LastExit "kubectl apply"

Write-Host "==> [4/4] Waiting for a healthy baseline (2/2 pods Ready)..."
kubectl rollout status deployment/nginx-demo --timeout=120s
Assert-LastExit "kubectl rollout status"
kubectl get pods -l app=nginx-demo -o wide

Write-Host @"

------------------------------------------------------------------
Baseline is live. You should see two Running pods above.

Next:
  1. Make sure the MCP server is reachable. Easiest on Windows is npx
     (no Go needed); the .cursor/mcp.json / .mcp.json config already does this:
       npx -y @strowk/mcp-k8s@latest --version
  2. Open this folder in Cursor (or Claude Code) and let it connect to the
     'k8s' MCP server (Cursor: Settings -> MCP).
  3. Ask the baseline question (see prompts/diagnosis-prompts.md):
       "Can you check the health of my cluster and describe the
        nginx-demo deployment?"
  4. Then break something:
       powershell -File scripts\03-break-it-scenarios.ps1 A break
------------------------------------------------------------------
"@
