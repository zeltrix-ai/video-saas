# F13 — Quality-First Candidate Generation

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Search broadly internally, then return only a small set of complete, grounded, useful clips that pass the declared quality gate.

## User workflow

Resolved request → generate internal pool larger than requested → refine boundaries → score/filter/deduplicate/compliance check → return up to requested count.

## Functional rules

- Internal pool size is separate from user-requested count.
- A candidate needs hook/context/payoff or another niche-appropriate complete arc.
- Critical grounding/compliance failures are hard rejects, not score penalties.
- Failure slices and latency/cost are recorded.

## AI responsibilities

Qwen proposes candidate arcs and reasons from the Video Map and directed constraints.

## Deterministic responsibilities

Validators enforce evidence, bounds, duration, overlap, dedupe, thresholds, ordering, and output count.

## Dependencies

- F08
- F09
- F12
- F40
- F41

## Acceptance cases

1. Returned candidates all meet hard gates.
2. Increasing requested count does not lower a hard threshold.
3. A weak source can return zero.
4. The same frozen input supports champion/challenger comparison.

## Required tests

T1 scoring/filter invariants; T2 model-adapter fixtures; T3 golden videos; T4 paired quality, slice, latency, memory, and cost.

## Non-goals

Guaranteed virality.
