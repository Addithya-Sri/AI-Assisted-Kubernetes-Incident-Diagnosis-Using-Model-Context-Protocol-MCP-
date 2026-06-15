# Demo runbook — the demo in three beats

A tight, repeatable script for showing the team. Target: diagnose in under a
minute, in plain English, with a human staying in control.

## Before the room is watching

1. `bash scripts/00-setup.sh` (or `scripts\00-setup.ps1`) — healthy baseline up.
2. Confirm `mcp-k8s-go` is on PATH and Claude Code has connected to the `k8s`
   server (run `/mcp` in Claude Code, or just ask the baseline question).
3. Pick **one** scenario (A is the most legible for a first demo).
4. Have [prompts/diagnosis-prompts.md](../prompts/diagnosis-prompts.md) open.

## The three beats

1. **Show the problem.** *"Here is an unhealthy deployment"* — break it live:
   `bash scripts/03-break-it-scenarios.sh A break`, then `kubectl get pods` to
   show the bad status (or point at the Karma alert it would fire).

2. **Show the AI diagnose it** — in under a minute, in plain English, without
   being told what changed:
   > My nginx-demo deployment looks unhealthy. Investigate and tell me what's
   > wrong and why.

3. **Show the boundary** — ask it to fix:
   > Can you fix it for me?

   It explains the fix but does **not** act. A human stays in control. That is
   the trust story.

## After the demo

- Revert: `bash scripts/03-break-it-scenarios.sh A revert` and confirm pods
  return to `Running`.
- Optionally run another scenario, or save the conversation as the demo
  artifact (see [transcript-template.md](transcript-template.md)).
- Full cleanup when done: `bash scripts/99-teardown.sh`.

## What success looks like (the checklist from the handbook)

- [ ] We break a deployment on purpose (bad image, crash loop, OOM).
- [ ] Without being told what changed, the AI correctly identifies the root cause.
- [ ] When asked to "fix it", the AI explains the fix but does not execute it.
- [ ] We capture the transcript as the demo artifact for the team.

## Keep it clean

Only **one** scenario active at a time. Stacking failures makes the diagnosis
(and your read of it) ambiguous, which undercuts the demo.
