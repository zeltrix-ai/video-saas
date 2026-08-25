# F36 + F38 acceptance contract

Run ID: `20260824-f36-f38-specialist-plan-foundation`

## Falsifiable hypothesis

If untrusted proposals are reduced to a strict versioned EditPlan whose trusted
identity is supplied only by the server, and every specialist stage is governed
by a typed contract plus F37/F48/F58 context, lineage, and reliability, then the
complete F36 and F38 T0-T3 contracts will pass with zero rejected-plan side
effects, zero fabricated evidence, and zero cross-context cache reuse.

## Invariants and measurable gates

- Unknown fields/actions/parameters, executable strings, model-supplied trusted
  IDs, invalid bounds, stale parents, lock conflicts, policy conflicts, and
  incompatible action sets fail before any database, storage, render, or job
  side effect.
- A successful plan changes exactly the previewed properties, preserves every
  listed property/lock, appends one F45 version, and has one idempotent execution.
- Every pipeline stage declares schemas, component/model version, timeout,
  retry/cancellation/attempt/checkpoint/resource/cache/failure policy, and
  retains exact F37 core context plus F48 lineage.
- Required-stage failure blocks downstream claims. Optional-stage failure is
  visible and cannot be represented as complete evidence.
- Cache keys include workspace, project, video, source checksum, inputs,
  contracts, component versions, policy, and release lineage. Any mismatch
  invalidates; no unrelated context can reuse an entry.
- All six F36 and eight F38 acceptance cases pass. All required dependency and
  product regressions pass. Required final failures and skips equal zero.

## Acceptance cases

F36: intended allowlisted execution; zero-side-effect rejection; accurate
preview; execution idempotency; rejection of trusted IDs/executable strings;
correct immutable F45 version and audit lineage.

F38: visible optional failure; blocking required failure; exact lineage on every
output; compatible cache reuse without leakage; deterministic invalidation;
truthful partial evidence; mini pipeline through F36 and deterministic execution;
F40/F41 evaluation of quality/resource/failure slices.

## Required tiers

- T0: schemas, allowlists, dependency graph, security boundaries, stage-contract
  completeness, syntax, migration and documentation consistency.
- T1: plan parsing/authorization/bounds/locks/staleness/compatibility/
  confirmation/idempotency; pipeline graph/cache/invalidation/failure/partial
  evidence/lineage.
- T2: deterministic model/tool/stage fakes, injection cases, database services,
  migration and clean-schema checks.
- T3: exact request to plan/preview/confirm/execution/F45/F58 plus one tiny
  specialist pipeline, deterministic render and QA handoff.
- T4: frozen F40 technical evaluation with quality proxy, failure slices,
  latency, memory, and local cost. No fake-model result may be described as real
  Qwen quality.

## Promotion and rollback

F36 or F38 is Implemented only after its whole functional contract and required
T0-T3 evidence pass. Evaluated additionally requires applicable T4 and human
review. T5 chaos/concurrency and T6 canary remain separate release gates.

Rollback uses `baseline/source-inventory.sha256` and
`baseline/clip_saas-pre-f36-f38.sql`; database restoration is destructive and
requires explicit authorization.
