# Exact project-video vertical-slice report

Run: `20260823-f02-f12-f37-f58-slice`  
Date: 2026-08-23 (Asia/Dhaka)

## Outcome

The requested first vertical slice is implemented and verified through T0-T3. A project can contain at least three stable video identities, one exact video is visibly selected, and every implemented request/job/analysis/candidate/edit/render path carries the server-validated `video_id`. The worker resolves that exact media asset without a first-primary `LIMIT 1` fallback.

Per-video requested quantity defaults to 3, is capped at 5, warns above 3, and remains a ceiling. The frozen silent fixture returned one qualifying candidate for a request of five; the worker did not pad the result.

## Implemented

- Immutable `project_videos` identities with stable rename/reorder behavior and archive-with-sibling preservation.
- Authorized video list/select/add/rename/reorder/settings/archive APIs and responsive project-video manager.
- Exact `context-envelope.v1` for selected project/video and optional candidate/edit context; stale cross-video child context is rejected.
- Exact video scope across generation requests, idempotent processing jobs, analysis runs, generation runs, candidates, edits, render jobs, progress, attempts, failures, and output paths.
- Legacy project-only resolution only when the authorized project has exactly one active video.
- Per-video fixed/AI clip count with default 3, maximum 5, visible quality warning, and no forced quota padding.
- Supporting F58 behavior: generation request idempotency plus video-scoped progress, attempt count, success, and failure state.

## Files changed

Database:

- `database/migrations/20260823_phase6_video_context.sql`
- `database/schema.sql`

Server/API:

- `web/src/VideoContext.php`
- `web/src/bootstrap.php`
- `web/public/api/videos.php`
- `web/public/api/video-context.php`
- `web/public/api/uploads.php`
- `web/public/api/projects.php`
- `web/public/api/generations.php`
- `web/public/api/candidates.php`
- `web/public/api/jobs.php`
- `web/public/api/edits.php`

Worker/UI:

- `worker/takeclipps_worker.py`
- `web/public/index.html`
- `web/public/assets/app.js`
- `web/public/assets/app.css`

Tests/documentation:

- `tests/integration/video-context-slice.ps1`
- `tests/unit/test_worker_pipeline.py`
- `tests/web/validate-video-context-slice.mjs`
- `tests/web/validate-confirmed-fixes.mjs`
- `docs/product/FEATURE_CATALOG.md`
- `docs/product/BASELINE_IMPLEMENTATION_AUDIT.md`
- `docs/product/DECISION_LOG.md`
- `docs/product/IMPLEMENTATION_ROADMAP.md`
- this QA run directory

## Database changes

- Added `project_videos` and backfilled existing primary source assets.
- Added project/video composite foreign-key scope to `processing_jobs`, `analysis_runs`, `generation_runs`, `edits`, and `render_jobs`.
- Added processing-job `request_id` and `context_schema_version`; unique requester/request prevents duplicate generation jobs.
- Changed generation-input default to 3 and added database constraints limiting requested counts to 1–5.
- Fresh import: 90 product tables and 164 foreign keys. Live database: 91 tables including `schema_migrations`, 164 foreign keys, all `mysqlcheck` table checks OK.

## Exact test results

- T0 video-context static regression: **26/26 passed**.
- T0 confirmed-fix regression: **11/11 passed**.
- T0 foundation/PWA regression: **17/17 passed**.
- T0 syntax: **31/31 PHP files**, JavaScript, and Python passed.
- T0 migration idempotency: **0 pending migrations**.
- T0 fresh schema: **90 tables**, **164 foreign keys**, project-video constraints/defaults verified.
- T0 live DB: phase-6 migration present; **0** cross-scope rows across jobs/analysis/generation/edits/renders; **0** out-of-range video/generation counts; all tables OK.
- T1 Python unit tests: **24/24 passed**.
- T2 Python component tests: **4/4 passed**.
- T3 exact-video live integration: **27/27 passed** using three frozen videos; project 35, videos 38/39/40, selected job 37, candidate 21.
- T3 existing full API regression: **72/72 passed**.
- Browser: desktop 1440×900 and mobile 390×844 passed exact-selection, warning, new-video default, 44 px touch target, responsive navigation, and overflow checks with no browser errors.

Earlier failing regression outputs and intermediate T3 harness/worker failures are intentionally retained in this directory. The authoritative post-fix artifacts carry `final` or `final-clean` in their names and the final `t3-api-results.json` reports 27 passed, 0 failed.

## Feature status

- **F12 — implemented.** Every specified acceptance case and required T0-T3 gate passed: independent per-video value, default 3, maximum 5, warning above 3, and fewer-than-requested behavior.
- **F02 — partial.** The three-video exact manager path passes T0-T3, but the feature specification's batch actions and T5 concurrent-job/deletion-race evidence are not complete.
- **F37 — partial.** Generation through render plus chat-ready context is exact and authorized through T0-T3, but batch/publication context and required T5 concurrency/security proof remain.
- **F58 — partial.** Only this slice's idempotency and video-scoped attempts/progress/failure support is complete. Cancellation, leases/heartbeats, bounded retry/backoff, resume/checkpoints, dead-letter review, and chaos/load gates remain.

## Remaining limitations

- No explicit multi-video batch operation is implemented.
- Project-default inheritance/override behavior from F03 is not implemented.
- Full job cancellation, automatic retry policy, lease recovery, resume, and dead-letter routing remain out of scope.
- T5 concurrency/load and T6 release/canary evidence were not required for this slice and were not claimed.
- Existing pre-migration nullable video columns remain for historical/non-video compatibility; every relevant new path in this slice writes an exact video ID.
- Model/media subjective quality is not promoted by this run; T4 frozen multi-niche human review remains separate.

## Rollback

Restore `database-pre-slice.sql` (SHA-256 `E05BA74BCE111D2194FAA45131C82E81282A526A2B02AED659E1E458A68E85E4`) and reverse the files listed above. Because this workspace has no Git metadata, `ROLLBACK_TARGET.md` is the exact rollback instruction and warns against overwriting post-slice user work.

## Recommended next dependency-complete slice

Complete **F01 + F03** and the remaining F02 project-management acceptance surface: create-empty/add workflows, project-default inheritance with visible per-video overrides, batch-selection rules, and the required concurrent-job/archive-deletion race gates. Do not begin chat, campaign guidelines, or another creative slice until that project context foundation is proven.
