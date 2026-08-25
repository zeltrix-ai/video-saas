# F58 Reliable Job Management — verification report

## Outcome

F58 is **implemented** at the repository's functional T0-T3 evidence tier. It
is not production-ready because T5 staging load/chaos and T6 canary execution
were unavailable.

Run date: 2026-08-24 Asia/Dhaka  
Frozen F58 contract SHA-256:
`4C4B29E47BBD673BBF151D197250C5843D74EBDB0A80290E37E446C557AE090B`  
Frozen F40 manifest SHA-256:
`1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`  
Frozen F41 registry SHA-256:
`16E7717DC179AE8895BCA355F1519F7920147EE8C5B47AF4D7A6C4C3D7C2AA09`

## Previous-slice verification

F41 was not accepted from its summary. Every saved checksum matched current
source/evidence; canonical dependency checks, F41 static/unit/component checks,
saved-evidence evaluation, catalog audit, and a fresh real F40-to-F41 decision
passed. The independent run is under `qa/runs/20260824-f41-reverification`.
F41 was also rerun as an F58 regression and passed 8/8.

## Acceptance evidence

| F58 acceptance/invariant | Evidence | Result |
|---|---|---|
| Atomic claim and universal lease | Two concurrent processes targeted one job; one lease and one attempt existed | Pass |
| Interruption and safe resume | Expired attempt was audited `interrupted`; attempt two reclaimed the exact checkpoint/context and succeeded | Pass |
| Duplicate generation | Exact-video regression returned one processing job and generation run for the same request ID | Pass |
| Cancellation safety | Queued cancellation was immediate/idempotent; running cancellation was acknowledged at a guarded checkpoint; child work remained terminal | Pass |
| Retry and backoff | Transient timeout scheduled deterministic future retry and resumed successfully | Pass |
| Exhaustion routing | Attempt-limit fixture became `dead_lettered` with no retry action | Pass |
| Checkpoints/progress | Checkpoints use `job-checkpoint.v1`; progress is bounded, monotonic completed work; stale leases fail closed | Pass |
| Exact reconnect/authorization | Owner/editor actions, viewer read-only reconnect, outsider non-disclosure, and exact project/video/guideline context passed | Pass |
| Resource and timeout policy | All 24 current stages match the worker's frozen wall/memory/output policy snapshot | Pass |
| Audit | Submission, claim, stage, retry, cancellation, interruption, and terminal events plus per-attempt outcomes are persisted | Pass |

## Implementation

- Added the deterministic Python job policy/state/checkpoint/backoff engine.
- Added universal transaction claims, opaque leases, heartbeats, stale-worker
  guards, versioned checkpoints, safe idempotent resume, cooperative
  cancellation, automatic retry/backoff, review/dead-letter routing, and
  wall/output resource enforcement to the worker.
- Added authorized PHP job snapshots, cancellation, and safe retry operations.
- Added reconnect, cancel, and retry controls to the responsive processing UI.
- Added relational stage-policy snapshots, attempt audit, event audit, new job
  state columns, and terminal `needs_review`/`dead_lettered` statuses.
- Made structure, candidate preview, and standalone render persistence safe to
  revisit after an interrupted claim.

## Database

Migration: `database/migrations/20260824_phase9_reliable_jobs.sql`.

The live database moved from 99 application tables plus migration metadata to
102 application tables plus migration metadata. A clean temporary database
imported the canonical schema and seed with 102 tables, 24 stage policies, and
both new terminal statuses, then was removed. `mysqlcheck` passed all 103
reported tables including migration metadata.

## Tests

- T0: product specification validation; eight JavaScript static suites;
  JavaScript, 39 PHP files, Python, 27 JSON artifacts, and 15 PowerShell files.
- T1: 57/57 Python unit tests and 6/6 PHP assertions.
- T2: 15/15 Python component tests, worker/database policy equivalence, clean
  schema/seed import, and MariaDB 103/103 table checks.
- T3: F58 16/16; exact-video 27/27; guideline 28/28; project management
  25/25; project concurrency 5/5; F40 8/8; F41 8/8.

Final T3 checks: **117/117**. Required assertion failures: **0**. Required
skips: **0**.

## Retained failures and fixes

- The preimplementation unit/static tests failed because the F58 engine,
  migration, API service, and UI actions did not exist; those red results are
  the expected baseline.
- A worker component fake lacked transaction/fetch methods; the fixture was
  corrected without changing production behavior.
- Existing guideline/video-context static tests assumed job columns lived in
  the thin API file. They now verify the same exact-context contract through
  `JobService`.
- The first concurrency assertion counted a second process claiming unrelated
  queued test work. A server-owned exact-job CLI selector was added for
  deterministic local operations; the final exact-job race passed.
- The first full exact-video run waited because an older higher-priority test
  job was globally claimable. Exact `--job-id` dispatch removed that test
  interference; the clean rerun passed 27/27.

## Partial features and dependencies

- F37 remains Partial. Its verified project/video/clip/guideline/chat/job
  context behavior stayed green, but the user-approved safeguard reserves its
  publication-context completion for F55.
- F45 remains Partial because it requires complete F37.
- F48 remains Partial because it requires F41, complete F45, and F58.
- F36/F38 and F05 remain blocked by that Phase 0 chain; no model-output or
  placeholder bypass was introduced.

Under the current publication-context safeguard there is no immediately valid
next Phase 0 implementation slice: F37 waits for F55, while F55 depends on
F26/F27/F30/F49/F54 and several of those transitively depend on F37/F45/F48.
A product dependency decision is required before the next slice; the smallest
safe next action is a bounded dependency-cycle decision, not implementation.

## Rollback

Rollback target is the pre-slice source inventory plus
`baseline/clip_saas-pre-f58.sql`, SHA-256
`F1DDDCC9A735F13807DBA77E2206D49E3D943869910CE52C49CB478FECC4F3FE`.
Reverse the phase-9 source/migration/UI changes and restore that image if a
database rollback is explicitly authorized. No rollback was executed.
