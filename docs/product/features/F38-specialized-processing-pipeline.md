# F38 — Specialized Processing Pipeline

- **Domain:** platform
- **Baseline status (2026-08-23):** partial

## Purpose

Assign transcription, diarization, vision, reasoning, ranking, rendering, and QA to components suited to each task rather than one model.

## User workflow

Media job → probe/preprocess → specialist analyses → versioned evidence → Qwen synthesis → ranker/edit planner → deterministic renderer → ClipGuard.

## Functional rules

- Each stage has typed input/output, version, timeout, retry policy, resource profile, and failure state.
- Partial evidence is labeled; downstream stages cannot fabricate missing modalities.
- Stages cache by compatible inputs and invalidate predictably.
- Fallbacks preserve truth and quality gates.

## AI responsibilities

Specialists include ASR/diarization/vision models; Qwen handles synthesis and intent; rankers evaluate candidates; semantic QA reviews outputs.

## Deterministic responsibilities

Orchestration, media transforms, schemas, caching, resource scheduling, retries, lineage, and renderer execution are application-owned.

## Dependencies

- F37 (verified core-context capability under D021; publication context is not required)
- F40
- F41
- F48
- F58

## Acceptance cases

1. Failure in one optional stage is visible and handled by policy.
2. A required-stage failure prevents unsupported downstream claims.
3. Every output records component/version lineage.
4. Cache reuse reduces repeat work without cross-video leakage.
5. Changed inputs or incompatible component/schema/policy versions invalidate
   cache entries deterministically.
6. Partial evidence remains explicitly labeled and cannot become a fabricated
   complete result.
7. The mini pipeline produces and safely executes an F36 plan with exact
   context, immutable edit lineage, deterministic rendering, and QA handoff.
8. F40/F41 can evaluate resource, cost, latency, quality, and failure slices.

## Required tests

T0 contracts/dependencies; T1 orchestration/cache; T2 stage fakes; T3 mini pipeline; T4 resource/quality slices; T5 chaos.

## Current evidence (2026-08-24)

The complete functional contract and T0-T3 gates pass under
`qa/runs/20260824-f36-f38-specialist-plan-foundation`. A frozen F40 technical
T4 run records resource, cost, latency, and failure slices, but uses an
explicit deterministic synthesis fake and makes no Qwen-quality claim. T5
chaos and T6 canary evidence remain unavailable; the feature is implemented,
not evaluated or production-ready.

## Non-goals

Using Qwen as ASR, database, renderer, and QA system simultaneously.
