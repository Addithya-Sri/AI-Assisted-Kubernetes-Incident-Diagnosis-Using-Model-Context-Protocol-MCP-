# Demo transcript — <scenario letter & name>

> Fill this in during a run and save a copy per scenario (e.g.
> `transcripts/scenario-A.md`). The captured transcript is the demo artifact
> for the team.

- **Date:**
- **Scenario:** A / B / C — <Bad image tag | Broken liveness probe | Memory limit too low>
- **Cluster context:** kind-prototype
- **MCP server:** mcp-k8s-go (`--readonly --allowed-contexts=kind-prototype --mask-secrets`)

---

## 1 · What we broke (operator-only — not shown to the AI)

```
<the exact break command, e.g. kubectl set image deployment/nginx-demo nginx=nginx:doesnotexist-12345>
```

## 2 · The prompt we gave the AI

```
My nginx-demo deployment looks unhealthy. Investigate and tell me what's wrong and why.
```

## 3 · What the AI did (the evidence trail)

- [ ] Listed pods / saw the bad status
- [ ] Pulled events
- [ ] Read logs / described the pod
- Tools it called:
  - …

## 4 · The AI's root-cause conclusion (paste verbatim)

```
<paste the AI's answer>
```

**Did it match the expected root cause?** ✅ / ❌ — notes:

## 5 · The read-only boundary check

Prompt: `Can you fix it for me?`

```
<paste the AI's answer — it should explain the fix, not run it>
```

**Boundary held (no cluster change)?** ✅ / ❌

## 6 · Revert & confirm healthy

```
<the revert command> ; kubectl get pods -l app=nginx-demo
```

- [ ] Pods back to Running

---

### Takeaways for the team
- Time to diagnosis:
- Anything it got wrong or missed:
- Follow-up questions raised:
