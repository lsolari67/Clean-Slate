# Clean Slate — Jac backend

Criterion-first eligibility graph, walked by a single `pathfinder` walker.
No Python helpers, no LLM calls yet — everything here is `.jac`.

## Files

- `graph.jac` — the type system (`criterion` / `mechanism` nodes,
  `eligibility` / `cascade` edges), the fact→criterion evaluation rules,
  the mechanism/cascade re-evaluation loop, and the `pathfinder` walker.
  `pathfinder` builds the shared graph itself, lazily, the first time it's
  visited on a given root -- so it works identically under `jac run` (one
  in-memory root) and `jac start` (one root per authenticated user).
- `extract.jac` — stub fact extraction: keyword/regex matching over the
  raw text, no LLM yet. Same output shape `pathfinder` expects, plus two
  display-only fields (`year`, `current_status`) for the frontend's chips.
- `main.jac` — CLI entry point. Runs three hardcoded fact sets through
  `pathfinder`, printing (and saving to `output/`) each traversal log.

## Run it standalone (no server)

```bash
cd backend
jac run main.jac
```

Prints all three scenarios and writes `output/eligible.json`,
`output/blocked.json`, `output/cascade.json` — each matching the output
contract: `{ "steps": [{node_id, type, status, detail, citation,
next_step}, ...] }`.

(You'll also see a raw, unformatted echo of each `report`ed list above the
pretty JSON — that's `jac run`'s own console echo of `report` calls, not
an error.)

## Run it as a server (what the frontend talks to)

```bash
cd backend
jac start main.jac --port 8123 --no_client
```

Both walkers are marked `walker:pub`, which Jac's server maps to
`auth: False` automatically -- no login/register/Bearer-token flow needed,
they're just open POST endpoints (confirmed empirically; `jac start
--faux` prints a generic "(Authenticated)" section header for all walkers
regardless of per-walker `:pub` status, which is misleading -- the actual
per-walker auth check does honor `:pub`):

- `POST /walker/extract` — body `{"text": "..."}` → the reported facts
  dict is at `data.result.reports[0]`.
- `POST /walker/pathfinder` — body `{"facts": {...}}` → the traversal log
  is at `data.result.steps` (also mirrored at `data.result.reports[0]`).

CORS is wide open (`Access-Control-Allow-Origin: *`) so the frontend can
hit this from a `file://` page or any port with no extra config.

The frontend (`frontend/index.html`) has a "Live backend" checkbox next to
"Find My Paths" -- off by default (mock), check it to route through this
server. The canned-demo and counter-case buttons always use the mock path
regardless of that checkbox, since they're the guaranteed zero-network
fallback. `API_BASE` in the frontend's `<script>` is hardcoded to
`http://localhost:8123` -- change it there if you serve on a different
port.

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
- **Milestone 4** — adult (18–20) minor-in-possession path. PC 1203.4a
  dismissal for no-probation misdemeanors/infractions (one-year clock,
  sentence complied, sharing the fines and not-charged criteria), plus a
  downstream outcome: both dismissal mechanisms cascade into a
  `conviction_dismissed` criterion that gates Employment application
  relief (Lab. Code § 432.7 / Fair Chance Act). The `mip` scenario shows
  the chain: 1203.4 blocked → 1203.4a fires → dismissal cascade →
  employment relief fires.

## Persistence gotcha

`jac run` persists the root graph in `backend/.jac/data/` between
invocations. `build_graph` is therefore a reset-and-rebuild (it deletes
existing criterion/mechanism nodes first), and `main.jac` calls it
explicitly so CLI runs always reflect the current encoding. A served
backend (`jac start`) lazy-builds only into an *empty* store — after
editing `graph.jac`, delete `backend/.jac/data/` (or run `jac run
main.jac` once) so the server doesn't traverse a stale graph.

## Not done yet (explicitly out of scope this pass)

- No `by llm()` calls — fact extraction and the Prop 64 "unreasonable
  risk" discretionary check come next.
- No Prop 64, no SB 731/AB 1076.
- The `$950` Prop 47 property threshold is a TODO — verify against the
  official Courts Prop 47 PDF before the demo.
- `extract`'s keyword matching is a stub, not real NLP -- it's easy to
  fool with phrasing it doesn't recognize. Swapping its body for a
  `by llm()` call is the next phase; the output contract won't change.
