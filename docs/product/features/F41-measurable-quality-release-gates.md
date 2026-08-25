# F41 — Measurable Quality Release Gates

- **Domain:** qa
- **Baseline status (2026-08-23):** missing

## Purpose

Define objective and human-reviewed conditions that every feature, model, prompt, ranker, renderer, and release must satisfy.

## User workflow

Change proposed → hypothesis/baseline/frozen inputs/gates declared → smallest tests → required promotion tiers → compare failures/resources → accept, reject, or hold.

## Functional rules

- Universal critical invariants are hard gates; averages cannot compensate for them.
- Every gate names metric, threshold, slice, evidence artifact, owner, and rollback target.
- Threshold changes are versioned decisions and never rewritten after seeing results.
- Status transitions in the catalog depend on evidence tier.

## AI responsibilities

AI may summarize evidence and identify regressions but cannot self-approve a subjective promotion.

## Deterministic responsibilities

Gate registry, metric computation, artifact linking, status checks, and promotion permissions are deterministic.

## Dependencies

- F40

## Acceptance cases

1. A critical grounding regression blocks promotion despite higher average score.
2. A change without frozen inputs cannot be approved as evaluated.
3. Reports include quality, failure slices, latency, memory, and cost.
4. Catalog status cannot exceed available evidence.

## Required tests

T0 gate schema/link checks; T1 aggregation/status rules; T2 known pass/fail reports; process audit.

## Non-goals

One unqualified composite score.
