# F45 Complete Edit History and Undo — QA report

Run ID: `20260824-f45-edit-history-undo`  
Date: 2026-08-24 (Asia/Dhaka)  
Result: **PASS — Implemented at T0-T3, not Production-ready**

## Decision and dependency verification

D021 was appended without deleting or rewriting D020. It resolves the
post-D020 dependency-cycle consequence by allowing verified F37 core context to
satisfy non-publication dependencies while leaving the publication extension
with F55. The product dependency validator and 12/12 D021 contract checks pass.

Independent source, artifact-hash, focused-test, and fresh T3 checks established:

- F41: Implemented at T0-T3; its frozen registry, evidence locks, catalog gate,
  and fresh 8/8 workflow pass.
- F58: Implemented at T0-T3; fresh reliability workflow passes 16/16.
- F37 core: verified for project/video/clip/guideline/chat/job/version context;
  fresh workflow passes 27/27. F37 remains Partial because publication context
  is deferred to F55.

## Falsifiable hypothesis and frozen evaluation

The predeclared hypothesis, invariants, gates, and rollback are in
`ACCEPTANCE.md`. Inputs are frozen in `INPUT_MANIFEST.md`; the rollback database
is `baseline/clip_saas-pre-f45.sql` with SHA-256
`C4BE276022501B52D7FB2FD687A13E2CE973069BD6D4F829DFCE69C6A24437A5`.
The red tests captured before implementation failed 0/19 static checks and could
not load the missing service, proving that the prior schema/helpers alone did
not satisfy F45.

## Implemented behavior

- Every committed manual, chat, regeneration, repair, undo, and restore action
  appends an immutable version with a same-edit parent, actor/request source,
  action/instruction, exact F37 core snapshot, affected and preserved properties,
  locks, component versions, checksum, timestamps, and append-only QA references.
- Undo/restore copy a chosen checkpoint into a new version. Undo never deletes
  or rewrites history and is itself undoable.
- An atomic current-version pointer and required expected parent reject stale
  concurrent requests before version, render, or job side effects.
- Autosaved drafts are stored separately from committed versions.
- Public/model-controlled requests cannot forge trusted source kinds or trusted
  IDs/context. Authorization and project/video/clip/version relationships are
  joined and validated server-side.
- Duplicate request IDs replay the same committed version. Render jobs retain
  exact edit-version and F58 context.
- The editor exposes a visible History tab with lineage, current status, Undo,
  and Restore controls. Browser verification found no console errors.

## Acceptance results

1. Valid parent plus actor/source for every commit — **PASS**.
2. Undo restores state and remains undoable — **PASS**.
3. Simultaneous same-parent race yields exactly one success and one typed 409,
   with zero stale side effects — **PASS**.
4. Repair, conversational, regeneration, and manual versions remain
   distinguishable; public source forgery is rejected — **PASS**.
5. Outsider and cross-project/video/version access is rejected — **PASS**.
6. F37 core and F58 reliability regressions remain green — **PASS**.

## Test results

| Tier | Result |
|---|---|
| T0 | PHP 45/45; JSON 159/159; PowerShell 16/16; F45 static 19/19; D021 12/12; F41 static 15/15; product spec/dependency validation pass; catalog audit 0 violations |
| T1 | Python 57/57; project-settings PHP 6/6; edit-history PHP 8/8 — total 71/71 |
| T2 | Python component 15/15; edit-history DB 10/10; mysqlcheck 105/105; fresh schema 104 tables and the immutable-version trigger |
| T3 | F45 19/19; F58 16/16; F37 core 27/27; guideline 28/28; project 25/25; project concurrency 5/5; F41 8/8 — total 128/128, plus browser UI/no-console-error verification |

Required T0-T3 failures: **0**. Required skips: **0**. T5 and T6 were not run.

The first phase-10 migration attempt failed safely when MariaDB could not create
a self-referential composite foreign key in the same `ALTER TABLE` as its
referenced unique index. The migration was split into idempotent index-then-key
steps and passed on rerun. A component check also initially attempted to read
trigger metadata with the restricted application account; the final regression
proves immutability behaviorally by attempting the forbidden update. Neither
superseded harness result is counted as a final pass.

## Files and migration

- Canonical decision/dependency docs: `DECISION_LOG.md`, roadmap, F37/F45/F36/
  F38/F54/F55 specs, architecture, workflows, QA matrix, catalog, and baseline
  audit. The manifest has no dependency edges and required no metadata change.
- Database: `database/schema.sql` and
  `database/migrations/20260824_phase10_edit_history.sql`.
- Backend/worker: `web/src/EditHistoryService.php`, `web/src/bootstrap.php`,
  `web/public/api/edits.php`, and `worker/takeclipps_worker.py`.
- UI: `web/public/index.html`, `web/public/assets/app.css`, and
  `web/public/assets/app.js`.
- Tests: F45 unit/component/integration/static tests, trusted chat/repair helpers,
  frozen fixtures, D021 validator, and the F41 evidence-index validator update.
- Evidence: this run directory and frozen evidence index v4.

## Status and limitations

- F45: **Implemented** at T0-T3.
- F37: **Partial**; F55 must implement and verify exact platform, destination,
  approved artifact/version, schedule/timezone, publication idempotency, cancel,
  and reschedule context.
- F58: **Implemented** at T0-T3; no regression found.

F45 is not Production-ready because multi-user staging concurrency/security/load
evidence (T5) and a documented/executed T6 canary and rollback drill are absent.
The local UI browser check is supportive, not a substitute for T5.

## Rollback and next slice

Rollback uses `ROLLBACK_TARGET.md` plus the pre-F45 database image. D021 remains
append-only even if implementation rollback is authorized. The recommended next
dependency-complete slice is **F48 — Monitoring, Versioning, and Rollback**.
F48 was not started in this run.
