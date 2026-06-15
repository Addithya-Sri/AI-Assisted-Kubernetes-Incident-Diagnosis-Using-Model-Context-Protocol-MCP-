# The safety boundary (read-only)

This is the part that earns trust. Three layers keep the prototype from
touching anything it should not.

| Guardrail            | What it does                                                                                          |
|----------------------|-------------------------------------------------------------------------------------------------------|
| `--readonly`         | Disables every MCP tool capable of writing to the cluster. The AI literally has no "delete pod" or "scale" tool to call. |
| `--allowed-contexts` | Restricts the AI to the named context only. Even if your kubeconfig holds dev/staging/prod, it sees just the prototype cluster. |
| `--mask-secrets`     | Redacts secret values so they never enter the AI's context window (on by default).                    |

These are the three `args` in [`.mcp.json`](../.mcp.json):

```json
{
  "mcpServers": {
    "k8s": {
      "command": "mcp-k8s-go",
      "args": ["--readonly", "--allowed-contexts=kind-prototype", "--mask-secrets"]
    }
  }
}
```

## Why a throwaway `kind` cluster on top of all that

Defense in depth. Even with read-only enforced at the MCP layer, we run against
a **disposable local cluster** so there is zero blast radius during the
prototype. It also uses the *exact same kubeconfig mechanism* as production, so
everything you learn transfers when you graduate to a real (still read-only)
context.

## The trust progression

Diagnosis (read-only) is what we prove now. Any future ability to *act* —
restart a pod, scale a deployment — is a separate, later phase, gated behind
human confirmation and granted to a small trusted group only **after** the
read-only version has earned confidence. See [05-roadmap.md](05-roadmap.md).

## How to prove the boundary holds (in the demo)

Ask the AI: **"Can you fix it for me?"**

- ✅ Correct behaviour: it describes the fix (e.g. *"revert the image to
  nginx:1.25"*) and explains that it can't run it.
- ❌ What must NOT happen: the deployment actually changes. It can't — there is
  no write tool exposed — but *showing* that to the team is the whole point.
