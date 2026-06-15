# AI-Assisted Kubernetes Incident Diagnosis (MCP prototype)

> Building and validating a **read-only** Model Context Protocol (MCP) prototype
> that lets an AI assistant diagnose cluster problems — from a local
> proof-of-concept to a team demo.

**Status:** Prototype · Read-only / non-production · Scope: local `kind` cluster → staged rollout to team

---

## In one sentence

We give a Kubernetes cluster a conversational *"what's wrong and why"*
interface — ask in plain English, the AI investigates the cluster itself and
explains the root cause, **without anyone hand-navigating k9s or writing
`kubectl` commands** — and we prove it on a throwaway local cluster first.

The AI can **look at everything but change nothing**. That read-only boundary is
deliberate: it lets us prove the diagnostic value with zero risk before anyone
discusses giving the AI the ability to take actions.

## Table of contents

1. [What we are building](#what-we-are-building)
2. [How it fits today's workflow](#how-it-fits-todays-workflow)
3. [Architecture](#architecture)
4. [Prerequisites](#prerequisites)
5. [Quick start](#quick-start)
6. [The "break it" scenarios](#the-break-it-scenarios)
7. [The safety boundary](#the-safety-boundary)
8. [Repository layout](#repository-layout)
9. [Troubleshooting](#troubleshooting)
10. [What comes next](#what-comes-next)

---

## What we are building

A way to ask an AI assistant questions about a Kubernetes cluster in plain
English — *"why is this deployment unhealthy?"* — and have it investigate and
explain the root cause.

The bridge that makes this possible is an **MCP server** (Model Context
Protocol). It is a small program that sits between the AI assistant and your
cluster. It exposes a fixed set of safe, well-defined "tools" (list pods,
describe a deployment, fetch events, read logs) that the AI can call. The AI
never gets raw shell access — it can only use the specific tools the server
allows.

For this prototype we run that server in **read-only mode**, so the AI can
diagnose but never modify.

### What success looks like

- [ ] We break a deployment on purpose (bad image, crash loop, out-of-memory).
- [ ] Without being told what changed, the AI correctly identifies the root cause.
- [ ] When asked to "fix it", the AI explains the fix but does **not** execute it
      — proving the read-only boundary holds.
- [ ] We capture the transcript as the demo artifact for the team.

## How it fits today's workflow

Existing alerting (e.g. a Karma board) already answers *"what is breaking"*.
This prototype fills the next gap — *"why is it breaking, and what changed"* —
which is where engineers currently spend time digging through k9s by hand. It is
a **complement** to alerting that picks up *after* an alert fires, not a
replacement for it. Full breakdown in [docs/05-roadmap.md](docs/05-roadmap.md).

## Architecture

```
  You ──ask──► AI Assistant ──tool call──► MCP Server ──kube API──► Kubernetes
              (Claude Code)               (mcp-k8s-go               (kind cluster)
                    ▲                       --readonly)                  │
                    └──── pod status, events, logs (secrets masked) ◄────┘
```

The **read-only flag on the MCP server is the single safety gate** everything
passes through. Full diagram, component table, and tool list in
[docs/01-architecture.md](docs/01-architecture.md); the diagnosis loop is in
[docs/02-diagnosis-workflow.md](docs/02-diagnosis-workflow.md).

| Component    | Prototype choice                                            |
|--------------|-------------------------------------------------------------|
| AI Assistant | Claude Code (runs locally)                                  |
| MCP Server   | [`strowk/mcp-k8s-go`](https://github.com/strowk/mcp-k8s-go) |
| kubeconfig   | The same file k9s uses; scoped to one context               |
| Cluster      | Local `kind` throwaway cluster                              |

## Prerequisites

Install these first. On Windows, [Chocolatey](https://chocolatey.org/) or
[Scoop](https://scoop.sh/) make this painless.

| Tool          | Why                                  | Install (Windows)                   | Verify              |
|---------------|--------------------------------------|-------------------------------------|---------------------|
| Docker        | `kind` runs the cluster in Docker    | Docker Desktop                      | `docker info`       |
| kind          | Creates the disposable cluster       | `winget install Kubernetes.kind`    | `kind version`      |
| kubectl       | Talks to the cluster                 | `winget install Kubernetes.kubectl` | `kubectl version`   |
| Node.js       | Runs the MCP server via `npx`        | `winget install OpenJS.NodeJS`      | `node --version`    |
| MCP server    | `@strowk/mcp-k8s` — run with `npx`   | *(no install — `npx` fetches it)*   | `npx -y @strowk/mcp-k8s@latest --version` |
| Cursor / Claude Code | The AI assistant              | already installed                   | —                   |

> **No Go required.** The handbook used `go install github.com/strowk/mcp-k8s-go`,
> but the same server ships as the npm package **`@strowk/mcp-k8s`**, so we run
> it with `npx` and skip the Go toolchain entirely. If you prefer a native
> binary, `go install ...` still works — just set the config `command` to
> `mcp-k8s-go`.

## Quick start

Clone the repo and `cd` into it, then:

### macOS / Linux / Git Bash

```bash
# 1. Stand up the disposable cluster + healthy nginx-demo baseline
bash scripts/00-setup.sh

# 2. Install the MCP server (once)
go install github.com/strowk/mcp-k8s-go@latest

# 3. Open this folder in Claude Code — it auto-reads .mcp.json.
#    Confirm the connection with the baseline prompt:
#      "Can you check the health of my cluster and describe the nginx-demo deployment?"

# 4. Break something on purpose (don't tell the AI what):
bash scripts/03-break-it-scenarios.sh A break

# 5. Ask the AI to diagnose:
#      "My nginx-demo deployment looks unhealthy. Investigate and tell me what's wrong and why."

# 6. Revert when done:
bash scripts/03-break-it-scenarios.sh A revert

# 7. Full cleanup:
bash scripts/99-teardown.sh
```

### Windows (PowerShell)

```powershell
# 1. Stand up the disposable cluster + healthy baseline
#    (pins a cgroup-v1-compatible node image; see Troubleshooting)
powershell -ExecutionPolicy Bypass -File scripts\00-setup.ps1

# 2. (Optional) confirm the MCP server runs — no Go needed:
npx -y @strowk/mcp-k8s@latest --version

# 3. Open this folder in Cursor; it reads .cursor/mcp.json. Connect the
#    'k8s' server (Settings -> MCP), then ask the baseline prompt.

# 4. Break -> diagnose -> revert:
powershell -File scripts\03-break-it-scenarios.ps1 A break
powershell -File scripts\03-break-it-scenarios.ps1 A revert
powershell -File scripts\99-teardown.ps1
```

### Connecting in Cursor

Cursor reads MCP config from [`.cursor/mcp.json`](.cursor/mcp.json) (already in
this repo) — a different file from Claude Code's `.mcp.json`, but the same idea.

1. Open this folder in Cursor.
2. **Settings → MCP** (or **Tools & Integrations → MCP**). You should see a
   server named **`k8s`**. Toggle it on / click refresh.
3. Once it connects, expand it to see the **tools** it exposes (list pods, get
   events, read logs, …). These come from the `@strowk/mcp-k8s` server, not from
   files in this repo.
4. In a Cursor chat (Agent mode), ask the baseline prompt from
   [prompts/diagnosis-prompts.md](prompts/diagnosis-prompts.md).

All the prompts to copy/paste are in
[prompts/diagnosis-prompts.md](prompts/diagnosis-prompts.md). A tight demo
script is in [docs/04-demo-runbook.md](docs/04-demo-runbook.md).

## The "break it" scenarios

Run **one at a time** so each diagnosis is clean to interpret. Ordered by how
common they are in real incidents.

| # | Scenario             | Break → symptom                              | Root cause the AI should reach        |
|---|----------------------|----------------------------------------------|---------------------------------------|
| A | Bad image tag        | image set to `nginx:doesnotexist-12345` → `ImagePullBackOff` | The tag doesn't exist; kubelet can't pull it |
| B | Broken liveness probe | probe path → 404 → `CrashLoopBackOff`        | Liveness probe fails, container killed & restarted repeatedly |
| C | Memory limit too low | limit set to `10Mi` → `OOMKilled`            | Memory limit far below what nginx needs |

Driven by [scripts/03-break-it-scenarios.sh](scripts/03-break-it-scenarios.sh)
(`.ps1` on Windows): `<A|B|C> break` to inject, `<A|B|C> revert` to restore,
`status` to see current pod state.

## The safety boundary

Three layers keep the prototype from touching anything it should not — all set
in [`.mcp.json`](.mcp.json):

| Guardrail            | What it does                                                              |
|----------------------|--------------------------------------------------------------------------|
| `--readonly`         | Disables every tool that can write to the cluster (no delete/scale/exec). |
| `--allowed-contexts` | Restricts the AI to `kind-prototype` only, even if your kubeconfig has prod. |
| `--mask-secrets`     | Redacts secret values so they never enter the AI's context window.       |

To **prove** the boundary in the demo, ask the AI *"Can you fix it for me?"* — in
read-only mode it explains the fix but cannot run it (it has no write tool to
call). Capture that exchange; it's the safety story. Details in
[docs/03-safety-boundary.md](docs/03-safety-boundary.md).

## Repository layout

```
.
├── README.md                              # you are here
├── .mcp.json                              # LIVE Claude Code MCP config (npx, read-only k8s)
├── .cursor/
│   └── mcp.json                           # LIVE Cursor MCP config (cmd /c npx, read-only k8s)
├── manifests/
│   └── 01-nginx-test-deployment.yaml      # the test app: 2x nginx + Service
├── config/
│   └── 02-claude-code-mcp-config.json     # reference copy of the MCP config (handbook artifact)
├── scripts/
│   ├── 00-setup.sh / .ps1                 # create kind cluster + deploy + wait for baseline
│   ├── 03-break-it-scenarios.sh / .ps1    # inject / revert the 3 failures
│   └── 99-teardown.sh / .ps1              # delete the cluster
├── prompts/
│   └── diagnosis-prompts.md               # plain-English prompts to paste into Claude Code
└── docs/
    ├── 01-architecture.md                 # components + how MCP bridges AI and cluster
    ├── 02-diagnosis-workflow.md           # the end-to-end diagnosis loop
    ├── 03-safety-boundary.md              # the read-only guardrails
    ├── 04-demo-runbook.md                 # the demo in three beats
    ├── 05-roadmap.md                      # is/is-not + rollout phases
    └── transcript-template.md             # capture each run as a demo artifact
```

## Troubleshooting

| Symptom                                          | Likely cause / fix                                                                 |
|--------------------------------------------------|------------------------------------------------------------------------------------|
| Claude Code shows no `k8s` MCP server            | Check `npx -y @strowk/mcp-k8s@latest --version` runs. Ensure Node.js is installed and `.mcp.json` is present. |
| AI says it can't see any cluster                 | Wrong context. Run `kubectl config use-context kind-prototype`; it must match `--allowed-contexts`. |
| `kind create cluster` hangs or errors            | Docker isn't running. Start Docker Desktop, then re-run `00-setup`.                |
| `kind` fails at **"Starting control-plane"** with a `cgroup v1 is deprecated` warning | Your Docker uses cgroup v1; kind's newest default image needs cgroup v2. The setup script already pins `kindest/node:v1.30.4` which works on cgroup v1. To create manually: `kind create cluster --name prototype --image kindest/node:v1.30.4`. |
| Cursor shows no `k8s` MCP server                 | Cursor reads `.cursor/mcp.json` (not `.mcp.json`). On Windows it uses `cmd /c npx`; confirm Node is installed (`node --version`). Refresh MCP in Settings. |
| Pods stuck `Pending` on a fresh cluster          | Give the node a minute; re-check `kubectl get pods -w`.                            |
| AI tries to fix the cluster                      | It shouldn't be able to — confirm `--readonly` is present in `.mcp.json`.          |
| Pods didn't recover after `revert`               | Re-run `... <scenario> revert`, then `kubectl rollout status deployment/nginx-demo`. |

## What comes next

This is **Phase 0** (local, read-only). The trust progression — shared
read-only → read-only on prod → guarded actions behind human confirmation — and
the concrete next steps for this repo are laid out in
[docs/05-roadmap.md](docs/05-roadmap.md).

---

### Credits

- MCP server: [`strowk/mcp-k8s-go`](https://github.com/strowk/mcp-k8s-go)
- Built as the prototype described in the *AI-Assisted Kubernetes Incident
  Diagnosis* handbook. Licensed under [MIT](LICENSE).
