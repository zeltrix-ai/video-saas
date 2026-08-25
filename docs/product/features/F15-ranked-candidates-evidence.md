# F15 — Ranked Candidates with Evidence

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Help users understand and trust candidate ordering through grounded evidence and interpretable score dimensions.

## User workflow

Results appear ordered → card shows source time, evidence, reason, quality/compliance state, and score details → user previews or challenges the recommendation.

## Functional rules

- Scores identify model/ranker version and calibrated meaning.
- Fixed heuristic constants must not be presented as measured virality probability.
- Evidence links seek to exact source intervals.
- Critical filters are shown separately from soft ranking.

## AI responsibilities

AI writes concise grounded reasons and may describe expected audience value without guaranteeing performance.

## Deterministic responsibilities

Ranker computes versioned features/scores; UI retrieves evidence; audit stores inputs and output order.

## Dependencies

- F09
- F13
- F14
- F41

## Acceptance cases

1. Every candidate has valid evidence and a non-generic reason.
2. Ties are deterministic or explicitly randomized under an experiment.
3. User can jump from evidence to source.
4. A rejected hard-gate item never appears merely because its average score is high.

## Required tests

T1 score monotonicity/calibration/serialization; T2 evidence joins; T3 UI; T4 human ranking preference and slice review.

## Non-goals

A deceptive single “viral score” presented as certainty.

