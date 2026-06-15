# The end-to-end diagnosis workflow

This is the flow we are proving — the same shape it would take in real use,
just on a safe local cluster. An alert (or a hunch) starts it; a plain-language
root-cause summary ends it.

```
        ┌─────────────────────────────┐
        │ Alert fires                 │   (Karma board / or you notice)
        │ (or you notice)             │
        └──────────────┬──────────────┘
                       ▼
        ┌─────────────────────────────┐
        │ You ask the AI in plain     │
        │ English                     │
        └──────────────┬──────────────┘
                       ▼
        ┌─────────────────────────────┐ ◄───────────────┐
        │ AI gathers evidence         │                 │
        │ list pods · describe ·      │                 │ no — gather more
        │ events · logs               │                 │
        └──────────────┬──────────────┘                 │
                       ▼                                 │
                  / Root cause \   ── no ────────────────┘
                 <  identified?  >
                  \ ___________ /
                        │ yes
                        ▼
        ┌─────────────────────────────┐
        │ Plain-language summary      │
        │ cause + suggested fix       │
        │ (NOT executed)              │
        └─────────────────────────────┘
```

## The key line in the loop

The final box says **"suggested fix (not executed)"**. In read-only mode the AI
proposes the remedy but a human runs it. That handover point is exactly what we
want to demonstrate to the team.

## What "good" looks like at each step

1. **You ask** — plain English, no kubectl: *"nginx-demo looks unhealthy, why?"*
2. **AI gathers evidence** — it should *call tools*, not guess: list pods →
   notice bad status → pull events / logs for the failing pod.
3. **Root cause** — it names the specific cause (bad image tag, failing probe,
   OOM) and cites the evidence it read.
4. **Summary** — cause + the fix it *would* run, explicitly not executed.

If evidence is inconclusive, a good assistant loops back and gathers more
before concluding — that is the dashed "no" arrow above.
