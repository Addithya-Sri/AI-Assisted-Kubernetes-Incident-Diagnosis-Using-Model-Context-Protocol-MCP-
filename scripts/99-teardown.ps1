# ---------------------------------------------------------------------------
# 99-teardown.ps1  —  Delete the disposable prototype cluster.
#                     (Windows / PowerShell equivalent of 99-teardown.sh)
#
# Usage:   powershell -File scripts\99-teardown.ps1
# ---------------------------------------------------------------------------
# "Continue" (not "Stop"): kind writes normal progress to stderr, which under
# Windows PowerShell 5.1 "Stop" would misread as a fatal error.
$ErrorActionPreference = "Continue"
$ClusterName = "prototype"

Write-Host "==> Deleting kind cluster '$ClusterName'..."
kind delete cluster --name $ClusterName
Write-Host "==> Done. Nothing from the prototype remains."
