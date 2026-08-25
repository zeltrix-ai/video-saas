# F01/F02/F03 project-management slice report

Run ID: `20260824-f01-f02-f03-project-management`

Baseline: [`20260823-f02-f12-f37-f58-slice`](../20260823-f02-f12-f37-f58-slice/REPORT.md)

## Outcome

The currently actionable project-management slice is implemented through T0-T3. F01, F02, and F03 meet every functional acceptance case in their specifications. F12 remains green without behavior changes. This is not a production-ready claim because no T5 staging environment was available.

## Acceptance cases addressed

### F01 — Project Creation and Video Upload

1. Empty project creation followed by adding a video: pass.
2. First-video upload can create its project: pass, including existing single-video compatibility.
3. Completed create/upload request replay: pass; the exact project, asset, and video are reused.
4. Malformed media: pass; rejected before analysis with a safe `invalid_video` response.

### F02 — Multi-Video Project Manager

1. Three videos in one project and independent open/manage behavior: pass.
2. Exact-video generation isolation from siblings: pass in both this run and the accepted F37 regression.
3. Rename/reorder identity stability: pass with optimistic project revisions.
4. Archive one video while preserving siblings: pass, including active-job conflict and local batch/archive race.

Batch submission accepts explicit active video IDs only and creates one traceable generation run, job, and resolved-settings snapshot per child. Invalid, archived, foreign-workspace, and replay requests were also exercised.

### F03 — Project Defaults and Video Overrides

1. Shared inheritance plus one stable override after a default change: pass.
2. Reset immediately resolves the current project default: pass.
3. Past generation settings remain immutable after later default changes: pass.

The UI visibly distinguishes `Inherited` and `Overridden`. The resolver is typed and model output cannot supply identity, SQL, paths, URLs, FFmpeg arguments, filters, shell commands, or code.

### Preserved behavior

- F12 remains default 3, maximum 5, per video, warning above 3, and a quality ceiling rather than a quota.
- Existing single-video projects retain implicit exact-video compatibility.
- Exact transcript, candidate, chat-ready, edit, render, and QA context remains video-scoped.

## Implementation

- Added idempotent empty-project creation and idempotent upload reservation/replay.
- Added typed revisioned project defaults, sparse per-video overrides, effective-source resolution, and immutable generation snapshots.
- Centralized single and batch generation construction in `GenerationService`.
- Added explicit batch request/child persistence, ownership validation, project locking, and per-child exact-video jobs.
- Added optimistic revisions to video reorder and project-default changes.
- Made archive transactional and reject videos with active jobs.
- Added project defaults, selected-video setting controls, exact batch selection, empty-project creation, and responsive management controls to the web UI.
- Fixed a browser-discovered account-switch defect by clearing cached project/video/job/settings context when the authenticated user changes.

## Database changes

Migration: `database/migrations/20260824_phase7_project_management.sql`

- `projects.create_request_id` and unique creator/request identity.
- `projects.videos_revision` for optimistic video-list concurrency.
- `project_defaults` with revisioned typed values.
- `project_video_setting_overrides` with sparse typed keys.
- `upload_requests` for upload idempotency and completed replay.
- `batch_generation_requests` and `batch_generation_items` for parent/child traceability.
- `generation_setting_snapshots` for immutable resolved values and per-value source.
- Backfills project defaults and snapshots for existing rows.

The migration applied once and then reported no pending migrations. A fresh MariaDB import produced 96 tables and 182 foreign keys. Live integrity checks found zero duplicate create/upload request keys, orphan overrides/snapshots, cross-project batch children, or out-of-range F12 counts; all 96 tables passed `mysqlcheck`.

## Changed files

### Product code and database

- `database/migrations/20260824_phase7_project_management.sql`
- `database/schema.sql`
- `web/src/ProjectSettings.php`
- `web/src/GenerationService.php`
- `web/src/bootstrap.php`
- `web/public/api/projects.php`
- `web/public/api/uploads.php`
- `web/public/api/videos.php`
- `web/public/api/project-settings.php`
- `web/public/api/generations.php`
- `web/public/api/batch-generations.php`
- `web/public/index.html`
- `web/public/assets/app.js`
- `web/public/assets/app.css`

### Tests and documentation

- `tests/fixtures/invalid-video.mp4`
- `tests/unit/project-settings-test.php`
- `tests/web/validate-project-management-slice.mjs`
- `tests/integration/project-management-slice.ps1`
- `tests/integration/project-management-concurrency.ps1`
- `docs/product/FEATURE_CATALOG.md`
- `docs/product/BASELINE_IMPLEMENTATION_AUDIT.md`
- `docs/product/IMPLEMENTATION_ROADMAP.md`
- `docs/product/DECISION_LOG.md`
- this QA run directory.

## Test results

| Gate | Result |
|---|---:|
| T0 project-management source/contract checks | 22/22 pass |
| T0 accepted exact-video/F12 static regression | 26/26 pass |
| T0 confirmed-fixes regression | 11/11 pass |
| T0 foundation/PWA regression | 17/17 pass |
| T0 PHP syntax | 35/35 pass |
| T0 JS and worker Python syntax | pass |
| T0 fresh schema | 96 tables, 182 FKs, pass |
| T1 project-settings unit | 6/6 pass |
| T1 Python unit regression | 24/24 pass |
| T2 Python component regression | 4/4 pass |
| T2 live database integrity | 0 integrity defects; 96/96 tables OK |
| T3 project-management API | 25/25 pass |
| T3 exact-video/F12 API regression | 27/27 pass |
| Local concurrency/race | 5/5 pass |
| T3 real browser | pass; see `BROWSER_EVIDENCE.md` |
| T5 staging/load/chaos | not available; not claimed |

Pre-fix red evidence is retained for the missing project slice and account-switch defect. Two initial local test commands also exposed harness-only issues (PowerShell sharing one fixture handle and an output-pipeline typo); both harnesses were corrected and rerun green. They were not product failures.

## Feature statuses

- **F01: implemented (T0-T3).** All four functional acceptance cases pass. T5 is absent, so not production-ready.
- **F02: implemented (T0-T3).** All four functional acceptance cases pass; explicit batch children and local concurrency/archive races pass. T5 is absent, so not production-ready.
- **F03: implemented (T0-T3).** All three functional acceptance cases pass. Future F39 creative-library values do not exist yet; when F39 is implemented, its version IDs must join this typed resolver/snapshot contract.
- **F12: implemented (preserved).** Both static and live regressions remain green.
- **F37: partial.** Generation and batch child context pass, but publication context cannot be completed before F55 provides real publication actions; T5 security/concurrency evidence is also absent.
- **F58: partial.** Scoped idempotency/progress is stronger, but cancellation, leases/heartbeats, automatic bounded retry/backoff, resume/recovery, dead-letter/review routing, and T5 chaos/load proof are not implemented.

## Remaining dependencies and limitations

- F55 is the exact future dependency for F37 publication context. No placeholder publication integration was invented.
- F39 remains missing; future creative-library defaults/overrides must use immutable approved IDs and generation snapshots.
- Third-party link import remains an F01 non-goal.
- T5 authorization/concurrency/load/chaos staging evidence was unavailable.
- Mobile-responsive rules and touch targets remain covered by source/foundation checks, but the in-app browser runner exposed only a fixed 1280×720 viewport in this run; no mobile-browser screenshot is claimed.

## Rollback target

See `ROLLBACK_TARGET.md`. The exact pre-slice database image is `database-pre-slice.sql` with SHA-256 `C79DC7B03404C647F9F92167FD7501D79023434E13B8A8DBC8C3563F171A42E7`.

## Recommended next dependency-complete slice

Implement **F04 Campaign Guideline Center** as the next bounded slice, together with only the document-job idempotency/recovery and project-context portions of F37/F58 that its upload, extraction, confirmation, and unreadable-file cases require. Stop before F05: F05 also depends on the still-missing F36 structured plan engine and incomplete F38 processing pipeline, so combining F05-F07 now would not be dependency-complete. Do not begin F55 publication work until its authentication, account-connection, and version-context dependencies form a complete slice.
