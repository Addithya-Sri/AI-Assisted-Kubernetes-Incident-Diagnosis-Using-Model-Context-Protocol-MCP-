#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# 03-break-it-scenarios.sh  —  Inject (or revert) ONE failure at a time.
#
# The whole point of the prototype: break the deployment on purpose, then ask
# the AI to diagnose it WITHOUT telling it what you changed. Run one scenario
# at a time — stacking failures makes the diagnosis (and your read of it)
# ambiguous, which undercuts the demo.
#
# Usage:
#   bash scripts/03-break-it-scenarios.sh <A|B|C> <break|revert>
#   bash scripts/03-break-it-scenarios.sh status        # show current pod state
#
# Scenarios:
#   A  Bad image tag          -> ImagePullBackOff / ErrImagePull
#   B  Broken liveness probe  -> CrashLoopBackOff
#   C  Memory limit too low   -> OOMKilled
# ---------------------------------------------------------------------------
set -euo pipefail

DEPLOY="deployment/nginx-demo"
CONTAINER="nginx"

usage() {
  grep '^#' "$0" | sed 's/^# \{0,1\}//'
  exit 1
}

show_status() {
  echo "==> Current state of nginx-demo:"
  kubectl get pods -l app=nginx-demo -o wide || true
  echo
  echo "    (Recent events — what the AI should be reading:)"
  kubectl get events --sort-by=.lastTimestamp 2>/dev/null | tail -n 10 || true
}

[[ $# -lt 1 ]] && usage

SCENARIO="$(echo "${1:-}" | tr '[:lower:]' '[:upper:]')"

if [[ "${SCENARIO}" == "STATUS" ]]; then
  show_status
  exit 0
fi

ACTION="${2:-}"
[[ "${ACTION}" != "break" && "${ACTION}" != "revert" ]] && usage

case "${SCENARIO}" in
  A)
    # Scenario A — Bad image tag -> ImagePullBackOff.
    # The kubelet cannot find the image, so the pod never starts.
    if [[ "${ACTION}" == "break" ]]; then
      echo "==> [A] Breaking: pointing image at a tag that does not exist..."
      kubectl set image "${DEPLOY}" "${CONTAINER}=nginx:doesnotexist-12345"
      echo "    Expect: pods stuck in ImagePullBackOff / ErrImagePull."
    else
      echo "==> [A] Reverting: restoring the good image tag..."
      kubectl set image "${DEPLOY}" "${CONTAINER}=nginx:1.25"
    fi
    ;;

  B)
    # Scenario B — Broken liveness probe -> CrashLoopBackOff.
    # The probe points at a path nginx answers with 404, so the kubelet
    # keeps killing and restarting the "unhealthy" container.
    if [[ "${ACTION}" == "break" ]]; then
      echo "==> [B] Breaking: repointing the liveness probe at a 404 path..."
      kubectl patch "${DEPLOY}" --type=json -p='[
        {"op":"replace","path":"/spec/template/spec/containers/0/livenessProbe/httpGet/path","value":"/healthz-does-not-exist"}
      ]'
      echo "    Expect: repeated restarts -> CrashLoopBackOff."
    else
      echo "==> [B] Reverting: restoring the liveness probe path to '/'..."
      kubectl patch "${DEPLOY}" --type=json -p='[
        {"op":"replace","path":"/spec/template/spec/containers/0/livenessProbe/httpGet/path","value":"/"}
      ]'
    fi
    ;;

  C)
    # Scenario C — Memory limit too low -> OOMKilled.
    # An unrealistically low limit causes the container to be killed for
    # exceeding it.
    if [[ "${ACTION}" == "break" ]]; then
      echo "==> [C] Breaking: setting an impossibly low memory limit (10Mi)..."
      kubectl set resources "${DEPLOY}" -c "${CONTAINER}" --limits=memory=10Mi
      echo "    Expect: last state OOMKilled."
    else
      echo "==> [C] Reverting: restoring the memory limit to 128Mi..."
      kubectl set resources "${DEPLOY}" -c "${CONTAINER}" --limits=memory=128Mi
    fi
    ;;

  *)
    echo "Unknown scenario '${SCENARIO}'. Use A, B, or C." >&2
    usage
    ;;
esac

echo
echo "==> Rollout will now churn. Watch it settle with:"
echo "      kubectl get pods -l app=nginx-demo -w"
echo "==> Then ask the AI to diagnose (do NOT tell it what you changed)."
