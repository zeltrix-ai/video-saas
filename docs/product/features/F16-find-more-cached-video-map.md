# F16 — Find More from Cached Video Map

- **Domain:** discovery
- **Baseline status (2026-08-23):** missing

## Purpose

Generate additional distinct candidates using existing analysis instead of retranscribing or reprocessing the source.

## User workflow

Review results → choose Find more → optionally refine direction → retrieve cached Video Map → exclude/penalize prior coverage → generate new passing results.

## Functional rules

- Reuse requires matching source checksum and compatible analysis versions.
- Previous candidates, accepted/rejected results, and current constraints inform coverage.
- A changed source or invalid cache triggers explicit reanalysis.
- Find more remains quality-gated and may return none.

## AI responsibilities

Qwen searches uncovered relevant regions or reframes the user's new direction using cached evidence.

## Deterministic responsibilities

Cache keys, lineage, exclusion sets, dedupe, job cost, and invalidation are deterministic.

## Dependencies

- F08
- F13
- F14
- F42
- F52
- F58

## Acceptance cases

1. Find more does not rerun unchanged ASR/Video Map stages.
2. New results are not semantic duplicates of prior results.
3. A new direction can intentionally revisit a region with an explanation.
4. Stale cache is never silently used.

## Required tests

T1 cache key/invalidation; T2 job-stage fakes; T3 repeated generation; cost/latency comparison.

## Non-goals

Searching other projects.

