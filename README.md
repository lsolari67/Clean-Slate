# Clean Slate

**A record-clearance pathfinder.** Describe your conviction history in plain language, and Clean Slate finds the legal sequence of steps to a cleared record — including the steps that unlock other steps.

> ⚠️ **This is screening, not legal advice.** Every result shows the specific rule or statute that applies and ends with a referral to a real legal-aid clinic. Clean Slate helps you understand what *might* be possible; it does not replace a lawyer.

---

## The idea

California record relief isn't a flat checklist — it's a **dependency graph**. Reducing a felony to a misdemeanor can unlock dismissal eligibility, which in turn unlocks outcomes like occupational licensing and housing. One fact about your case can light up several downstream possibilities at once.

Clean Slate models that structure directly: your history goes in as text, gets extracted into facts, and a walker traverses the graph to surface the actual multi-hop path from where you are to a cleared record.

## Why Jac

This is a genuine multi-hop cascade, not a simulated one. The relief rules form real nodes and edges, and resolving a path means walking that graph. Jac's object-spatial programming model (nodes / edges / walkers) maps onto the problem instead of being bolted onto a plain script — the graph *is* the domain.

## How it works

1. **Story in.** The user describes their situation in plain language.
2. **Facts extracted.** A single LLM call pulls structured facts from the story — offense, year, sentence status — surfaced as editable chips.
3. **Walker runs.** A walker traverses the criteria graph and lights up the multi-hop path: e.g. *reduction → dismissal → "now eligible for X license."*
4. **What-if.** Change one fact (say, "still on probation") and the path gates at the first blocking node, showing the required wait time.

Every path ends with the statute that applied and a referral — never just a verdict.

## Relief mechanisms encoded

Roughly in order of stability:

1. **Dismissal after completed probation** — the most stable mechanism.
2. **Dismissal without probation** — PC 1203.4a (fine/community-service
   sentences, e.g. the typical adult minor-in-possession case; one-year clock).
3. **Felony → misdemeanor reduction** — Prop 47 (2014).
4. **Employment application relief** — Lab. Code § 432.7 / Fair Chance Act,
   unlocked by either dismissal via a cascade edge.
5. **Marijuana conviction relief** — Prop 64 (2016). *(not yet encoded)*
6. **Automatic relief** — SB 731 / AB 1076 (newest layer; verify current scope before relying on it). *(not yet encoded)*

## Architecture

Clean Slate is built **criterion-first**, not mechanism-first:

- **Shared criteria as nodes.** Offense type, sentence completed, waiting period, excluded-offense flags — the graph structure comes before any single mechanism is complete.
- **Mechanisms wired to shared criteria.** Multiple relief paths connect to the same criterion nodes, including at least one real cascade edge so paths can chain.
- **LLM at the edges only.** One extraction call up front; `by llm()` reasoning reserved for genuinely ambiguous nodes (e.g. whether an offense is a "wobbler").
- **Visualization is the core.** The multi-hop path lighting up on screen is the whole point of the tool.

## Data

Not scraped — this is public statutory text and legal-aid summaries, **hand-encoded into graph nodes**. No API, no key, no rate-limit risk. Each mechanism is cross-checked against an authoritative source plus an advocacy-org summary before it's trusted.

Primary sources:

- [courts.ca.gov self-help](https://www.courts.ca.gov/selfhelp.htm) — plain-language, authoritative
- Californians for Safety and Justice / Root & Rebound reentry guides
- Code for America's *Clear My Record* project writeups

## Built for JacHacks

Tracks: **Social Impact** (primary), **Best JacHammer**, **Best Use of Jaclang**.
