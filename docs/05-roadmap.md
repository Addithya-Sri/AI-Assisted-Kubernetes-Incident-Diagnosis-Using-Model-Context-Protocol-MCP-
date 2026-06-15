# Roadmap — what this is, what it is not, and what comes next

## This prototype IS / is NOT

| This prototype **IS**                                            | This prototype is **NOT**                                      |
|------------------------------------------------------------------|----------------------------------------------------------------|
| A read-only diagnostic assistant for cluster troubleshooting.    | An autonomous agent that fixes or changes the cluster.         |
| A complement to existing alerting — it picks up *after* an alert. | A replacement for Karma, Grafana, or existing alerting.        |
| Scoped to one local cluster context during the prototype.        | Connected to production (not yet — that is a later, gated phase). |
| Using the same kubeconfig the team already drives with k9s.      | Requiring any new cluster-side install or distribution change. |

**Where it fits today:** alerting already answers *"what is breaking"*. This
fills the next gap — *"why is it breaking, and what changed"* — which is where
engineers currently spend time digging through k9s by hand.

## Suggested rollout phases after the prototype lands

| Phase                      | Scope                          | Access                                                      |
|----------------------------|--------------------------------|-------------------------------------------------------------|
| **0 — Prototype** *(now)*  | Local `kind` cluster           | Read-only                                                   |
| 1 — Shared read-only       | Staging / non-prod context     | Read-only, dedicated least-privilege ServiceAccount         |
| 2 — Read-only on prod      | Production, scoped namespaces  | Read-only, audited service account                          |
| 3 — Guarded actions        | Specific safe operations       | Write tools behind human confirmation, trusted group only   |

## Natural follow-on

Once cluster diagnosis is trusted, the same pattern extends to CI/CD pipelines —
*"what changed and why did the pipeline fail"* — closing the loop between an
alert, the cluster state, and the deploy that caused it.

## Concrete next steps for *this* repo

- [ ] Run all three break scenarios end-to-end and capture transcripts under a
      `transcripts/` folder (use [transcript-template.md](transcript-template.md)).
- [ ] Demo to the team using [04-demo-runbook.md](04-demo-runbook.md).
- [ ] If the team is convinced, scope a **Phase 1** least-privilege read-only
      `ServiceAccount` + kubeconfig for a staging context (no code change here —
      only `--allowed-contexts` and the kubeconfig change).
- [ ] Decide governance for any eventual write tools (who, what operations,
      what confirmation step) *before* enabling them.
