# F36 + F38 specialist-plan foundation report

Run ID: `20260824-f36-f38-specialist-plan-foundation`

## Outcome

F48 was independently reverified from current source and saved evidence before
implementation. F36 and F38 pass their complete functional acceptance
contracts and required local T0-T3 gates and are Implemented. F37 remains
Partial for its F55 publication extension. F45, F48, and F58 remain
Implemented at T0-T3.

The technical T4 run uses the unchanged frozen F40 manifest and a declared
deterministic synthesis fake. It measures contract/resource/failure behavior
only and does not establish real-Qwen quality or Evaluated status. T5 chaos and
T6 canary evidence are unavailable.

## Implemented behavior

- Versioned strict EditPlan proposal and trusted-plan schemas, server-owned
  F37 context, allowlisted actions/parameters, deterministic validation,
  accurate preview, confirmation, idempotency, safe compilation, audit, F45
  immutable edit versions, F58 render jobs, and F48 lineage.
- Eleven typed specialist stages from probe through QA handoff, with complete
  contract metadata, required/optional failure policies, truthful partial
  evidence, exact scoped/versioned caching, deterministic invalidation, and
  lazy Qwen synthesis cache reuse.
- Project-authorized APIs and an inspectable Plan UI.
- Phase-12 schema and migration for plans, actions, executions, events,
  pipeline runs, stage runs, cache entries, and QA handoffs.

## Acceptance results

- F36: 6/6 acceptance cases pass.
- F38: 8/8 acceptance cases pass.
- T3 mini end-to-end: 20/20 checks pass.
- T4 technical evaluation: 8/8 gates pass across six frozen niche fixtures.
- Browser: preview, affected/preserved properties, confirmation state, and
  application control were visually verified. No mobile-specific claim is made.

## Model and specialist execution

Production code paths retain real ffprobe, FFmpeg, Faster-Whisper, OpenCV,
Qwen, and rule-ranker adapters. T3 executes real probing, preprocessing,
OpenCV structural analysis, deterministic FFmpeg rendering, persistence, F36,
F45, F48, and F58. It reuses the fixture transcript and uses the explicitly
labeled `deterministic-test-adapter.v1` instead of Qwen. Therefore no real-Qwen
quality claim is made and paired subjective human review was not triggered by
this slice, which did not change a production prompt, model, retrieval, or
ranking output.

## Known corrected failures

The retained failure artifacts record: an initial migration column mismatch;
two pre-fix T3 failures; an outdated F58 static allowlist assertion; a
background-worker race in the first guideline regression attempt; an F41
harness invocation missing its copied tier artifacts; and one mistyped product
validator command. Each in-scope issue or harness problem was corrected and the
affected final gate rerun. Final required-gate failures are zero.

## Rollback and limitations

The pre-slice database dump is
`baseline/clip_saas-pre-f36-f38.sql`, SHA-256
`7DEDA85B68799753B5469678D56608EC3ECF0C37B8DBE8BEDA75F5E154ABE1A8`.
Source rollback is the bounded phase-12 file inventory documented in
`ROLLBACK_TARGET.md`; unrelated user work must remain intact. Database restore
is destructive and was not performed.

F36/F38 are not Production-ready without affected T5 evidence and a documented
and executed T6 canary/rollback. F38 is not Evaluated because real-model frozen
T4 quality and required human review have not passed.
