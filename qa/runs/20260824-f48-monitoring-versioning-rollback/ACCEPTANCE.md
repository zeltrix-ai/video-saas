# F48 predeclared acceptance contract

## Falsifiable hypothesis

A server-owned release pointer plus immutable release snapshots will make every new operation traceable and rollback-safe: after a challenger rollback, new work resolves the prior approved bundle while existing generation, job, edit, render, and artifact lineage remains unchanged.

## Invariants and acceptance cases

1. A failed operation identifies an exact release snapshot and every applicable component slot; unknown information is recorded as unavailable with a reason and is never fabricated.
2. Promotion requires an approved target and a known rollback bundle. Pause, rollback, and recovery are deterministic, optimistic-concurrency-safe, idempotent, and audited.
3. Rollback changes only the authoritative pointer used by new work. Existing snapshots and F45 history are immutable.
4. Historical work exposes its exact manifest and declared reproducibility limitations.
5. A single invalid/difficult input is isolated; a systemic alert requires the frozen minimum-event, distinct-input, and failure-rate thresholds.
6. Only workspace owners/admins may view sensitive operational records or promote, pause, rollback, or recover. Telemetry rejects source content and unsafe dimension keys.
7. F41, F45, F58, F37-core, project, and guideline regressions remain green.

## Required tiers and measurable gates

- T0: schema, PHP/JS syntax, version completeness, documentation/dependency consistency, security validator — zero failures.
- T1: release pointer, event sanitizer, alerts, lineage, retention, authorization, rollback rules — zero failures.
- T2: clean/live migration, registry, telemetry, alert, rollback, idempotency and isolation component tests — zero failures.
- T3: API/UI mini E2E covering promote/pause/recover/rollback and new-vs-existing lineage — zero failures.
- Browser: authorized monitoring surface renders current release, lineage, alert, and audit state; unauthorized controls are not exposed.
- Regressions: all affected F41, F45, F58, F37-core, project, and guideline tests pass.

T5 alert/load/concurrent-user rollback drills and T6 executed canary are outside this local run and block Production-ready status.
