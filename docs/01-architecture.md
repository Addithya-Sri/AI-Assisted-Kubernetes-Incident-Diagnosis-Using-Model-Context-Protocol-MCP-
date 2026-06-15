# Architecture — how the pieces fit together

Four components. The AI assistant talks to the MCP server; the MCP server
talks to the Kubernetes API using your kubeconfig; the cluster is whatever
that kubeconfig points at. **The read-only flag lives on the MCP server — it
is the single gate everything passes through.**

```
  ┌──────────────┐  asks   ┌──────────────┐ tool call ┌──────────────────┐ kube API ┌──────────────┐
  │ You /        │ ──────► │ AI Assistant │ ────────► │   MCP Server     │ ───────► │  Kubernetes  │
  │ On-call eng. │         │ (Claude Code)│           │   mcp-k8s-go     │          │ (kind cluster)│
  └──────────────┘         └──────────────┘           │   --readonly     │          └──────────────┘
                                  ▲                    └──────────────────┘                 │
                                  │   data flows back: pod status, events, logs             │
                                  └─────────────────── (secrets masked) ────────────────────┘
```

*The read-only flag on the MCP server is the single safety gate.*

## Components

| Component     | Role                                                                 | Prototype choice                          |
|---------------|----------------------------------------------------------------------|-------------------------------------------|
| AI Assistant  | Turns your question into tool calls, reads results, explains.        | Claude Code (runs locally)                |
| MCP Server    | Exposes safe cluster tools; enforces read-only & secret masking.     | [`strowk/mcp-k8s-go`](https://github.com/strowk/mcp-k8s-go) |
| kubeconfig    | The credential/context that says which cluster & what access.        | The same file k9s uses; scoped to one context |
| Cluster       | The thing being inspected.                                           | Local `kind` throwaway cluster            |

## What is MCP, in one paragraph

The **Model Context Protocol** is the bridge that lets an AI assistant call a
fixed set of safe, well-defined "tools" (list pods, describe a deployment,
fetch events, read logs) instead of getting raw shell access. The AI can only
use the specific tools the server allows. For this prototype we run that server
in **read-only mode**: the AI can look at everything but change nothing. That is
deliberate — it lets us prove the diagnostic value with zero risk before anyone
discusses giving it the ability to take actions.

## Tools the AI gets (read-only subset of mcp-k8s-go)

- List / describe contexts and namespaces
- List nodes, pods, and **events**
- Describe resources (deployments, pods, services)
- Retrieve pod **logs**

With `--readonly`, every tool that could *write* to the cluster (create, patch,
delete, scale, exec) is disabled — the AI literally has no "delete pod" or
"scale deployment" tool to call.
