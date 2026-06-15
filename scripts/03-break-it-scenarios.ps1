# ---------------------------------------------------------------------------
# 03-break-it-scenarios.ps1  —  Inject (or revert) ONE failure at a time.
#                               (Windows / PowerShell equivalent of the .sh)
#
# Break the deployment on purpose, then ask the AI to diagnose it WITHOUT
# telling it what you changed. Run ONE scenario at a time.
#
# Usage:
#   powershell -File scripts\03-break-it-scenarios.ps1 <A|B|C> <break|revert>
#   powershell -File scripts\03-break-it-scenarios.ps1 status
#
# Scenarios:
#   A  Bad image tag          -> ImagePullBackOff / ErrImagePull
#   B  Broken liveness probe  -> CrashLoopBackOff
#   C  Memory limit too low    -> OOMKilled
# ---------------------------------------------------------------------------
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Scenario,

    [Parameter(Position = 1)]
    [ValidateSet("break", "revert")]
    [string]$Action
)

# Note: we use "Continue" (not "Stop"). kubectl writes normal output to stderr,
# and under Windows PowerShell 5.1 "Stop" would turn that into a fatal error.
$ErrorActionPreference = "Continue"
$Deploy    = "deployment/nginx-demo"
$Container = "nginx"

function Show-Status {
    Write-Host "==> Current state of nginx-demo:"
    kubectl get pods -l app=nginx-demo -o wide
    Write-Host ""
    Write-Host "    (Recent events - what the AI should be reading:)"
    kubectl get events --sort-by=.lastTimestamp | Select-Object -Last 10
}

if ($Scenario.ToUpper() -eq "STATUS") {
    Show-Status
    return
}

if (-not $Action) {
    throw "Action required: 'break' or 'revert'. Example: ... 03-break-it-scenarios.ps1 A break"
}

switch ($Scenario.ToUpper()) {
    "A" {
        # Bad image tag -> ImagePullBackOff. The kubelet cannot find the image.
        if ($Action -eq "break") {
            Write-Host "==> [A] Breaking: pointing image at a tag that does not exist..."
            kubectl set image $Deploy "$Container=nginx:doesnotexist-12345"
            Write-Host "    Expect: pods stuck in ImagePullBackOff / ErrImagePull."
        } else {
            Write-Host "==> [A] Reverting: restoring the good image tag..."
            kubectl set image $Deploy "$Container=nginx:1.25"
        }
    }
    "B" {
        # Broken liveness probe -> CrashLoopBackOff. Probe path returns 404.
        $breakPatch  = '[{"op":"replace","path":"/spec/template/spec/containers/0/livenessProbe/httpGet/path","value":"/healthz-does-not-exist"}]'
        $revertPatch = '[{"op":"replace","path":"/spec/template/spec/containers/0/livenessProbe/httpGet/path","value":"/"}]'
        if ($Action -eq "break") {
            Write-Host "==> [B] Breaking: repointing the liveness probe at a 404 path..."
            kubectl patch $Deploy --type=json -p=$breakPatch
            Write-Host "    Expect: repeated restarts -> CrashLoopBackOff."
        } else {
            Write-Host "==> [B] Reverting: restoring the liveness probe path to '/'..."
            kubectl patch $Deploy --type=json -p=$revertPatch
        }
    }
    "C" {
        # Memory limit too low -> OOMKilled.
        if ($Action -eq "break") {
            Write-Host "==> [C] Breaking: setting an impossibly low memory limit (10Mi)..."
            kubectl set resources $Deploy -c $Container --limits=memory=10Mi
            Write-Host "    Expect: last state OOMKilled."
        } else {
            Write-Host "==> [C] Reverting: restoring the memory limit to 128Mi..."
            kubectl set resources $Deploy -c $Container --limits=memory=128Mi
        }
    }
    default {
        throw "Unknown scenario '$Scenario'. Use A, B, or C."
    }
}

Write-Host ""
Write-Host "==> Rollout will now churn. Watch it settle with:"
Write-Host "      kubectl get pods -l app=nginx-demo -w"
Write-Host "==> Then ask the AI to diagnose (do NOT tell it what you changed)."
