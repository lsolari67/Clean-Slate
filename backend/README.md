# Clean Slate — Jac backend

Criterion-first eligibility graph, walked by a single `pathfinder` walker.
No Python helpers, no LLM calls yet — everything here is `.jac`.

## Files

- `graph.jac` — the type system (`criterion` / `mechanism` nodes,
  `eligibility` / `cascade` edges), the fact→criterion evaluation rules,
  the mechanism/cascade re-evaluation loop, and the `pathfinder` walker.
- `main.jac` — builds the graph once and runs three hardcoded fact sets
  through it, printing (and saving to `output/`) each traversal log.

## Run it

```bash
cd backend
jac run main.jac
```

Prints all three scenarios and writes `output/eligible.json`,
`output/blocked.json`, `output/cascade.json` — each matching the frontend's
mock contract: `{ "steps": [{node_id, type, status, detail, citation,
next_step}, ...] }`.

(You'll also see a raw, unformatted echo of each `report`ed list above the
pretty JSON — that's `jac run`'s own console echo of `report` calls, not
an error.)

## What's implemented

- **Milestone 1** — `criterion` / `mechanism` nodes, `eligibility` /
  `cascade` edges, shared across mechanisms.
- **Milestone 2** — PC 1203.4 dismissal wired end-to-end on hardcoded
  facts: probation completed, fines/restitution paid, no state prison
  sentence, not currently charged, current offense level is a misdemeanor.
  `eligible` and `blocked` scenarios confirm the walker names the exact
  blocking criterion.
- **Milestone 3** — Prop 47 reduction added, sharing the graph. Its cascade
  edge rewrites `current_offense_level` to misdemeanor on firing. The
  `cascade` scenario starts with a felony that blocks 1203.4 directly, and
  shows 1203.4 re-evaluate and fire *after* Prop 47 fires — logged as
  separate, later steps. Re-evaluation is capped at 3 passes.

## Not done yet (explicitly out of scope this pass)

- No `by llm()` calls — fact extraction and the Prop 64 "unreasonable
  risk" discretionary check come next.
- No Prop 64, no SB 731/AB 1076.
- The `$950` Prop 47 property threshold is a TODO — verify against the
  official Courts Prop 47 PDF before the demo.
- `pathfinder` is marked `walker:pub` so it's already REST-servable via
  `jac start` (its `facts` field becomes the request body, `report`
  becomes the response), but standing up and testing that server is
  deferred per the spec's own fallback allowance — the stdout/file output
  above is the verified path for now.
