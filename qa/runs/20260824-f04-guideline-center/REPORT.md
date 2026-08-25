# F04 Campaign Guideline Center — verification report

## Outcome

F04 is **implemented** at the repository's functional T0-T3 evidence tier. The final declared suites have zero failures. F37 and F58 remain **partial**: this slice adds only exact guideline-document context and document-job idempotency/lease recovery.

Run date: 2026-08-24 Asia/Dhaka  
Frozen fixture manifest: `tests/fixtures/guidelines/manifest.json`  
Manifest SHA-256: `3EC4963BCA0C81B5149CF4020682276DF9A3CF099BFBFEB217670D2E5451F99B`

## Hypothesis and result

For a fixed authorized project and request ID, server validation plus a leased deterministic document job creates at most one immutable guideline version, produces deterministic normalized text, preserves exact requester/workspace/project/version context, and never allows a failed version to become current.

**Result: supported.** The final F04 mini end-to-end suite passed 28/28 assertions, including a concurrent duplicate request, concurrent first-source selection, and an expired-lease recovery. Live integrity queries reported zero orphan versions, cross-project document jobs, duplicate request keys, invalid current pointers, or failed selected versions.

## Acceptance evidence

| Acceptance case | Evidence | Result |
|---|---|---|
| PDF, DOCX, TXT, Markdown and pasted text extract deterministically | 4/4 parser components plus T3 format/paste cases | Pass |
| Original and derived provenance is traceable | T3 checks version, asset, checksums, uploader, timestamps, parser/status and job | Pass |
| Immutable version replacement | Prior source/text hashes and length unchanged after creating/selecting another version | Pass |
| One explicit current source | Transactional pointer and status transition; zero invalid-current rows | Pass |
| Safe malformed-input handling | Corrupt PDF/DOCX and encrypted PDF fail in parser job; empty, unsupported and oversized inputs fail before job; none becomes current | Pass |
| Authorization | Outsider receives 404; viewer may view/download but receives 403 for upload/select; owner manages | Pass |
| Exact context isolation | Job exposes exact project and guideline version; cross-project select is 404; zero context-mismatch rows | Pass |
| Idempotent duplicate intake | Sequential file retry and two concurrent paste requests reuse one request/version/job | Pass |
| Concurrent current-source selection | Two simultaneous first-selection requests serialize on the project guideline center and leave exactly one current version | Pass |
| Interrupted-job recovery | Expired running lease reclaimed, attempt advances from 1 to 2, one version succeeds | Pass |
| Untrusted document boundary | Injection fixture remains literal `untrusted` text; browser finds zero injected script nodes | Pass |
| Source selection versus AI rules | UI and API state `ai_rules_confirmed=false`; no F05/F06 extraction/enforcement was added | Pass |
| Responsive live workflow | Browser upload-equivalent paste → queued → draft → current; mobile and desktop captures; zero browser errors | Pass |

## Gate results

- T0 static: F04 20/20; project-management regression 22/22; exact-video regression 26/26; confirmed-fix regression 11/11; foundation/PWA 17/17.
- T0 syntax: JavaScript 1/1; PHP 37/37 files; Python compilation 2/2 modules.
- T0 database: fresh import 99 tables and 196 foreign keys; 3 guideline tables and all 5 document-job context/lease columns present.
- T1: PHP project settings 6/6; Python unit 29/29, including 5 F04 units.
- T2: Python components 8/8, including 4 frozen document-fixture components. Live `mysqlcheck` reports all 99 tables OK.
- T3 F04: 28/28.
- T3 regressions: project management 25/25; exact-video 27/27; project concurrency/races 5/5.
- Browser: 0 console errors/warnings; 390x844 has no horizontal overflow and all F04 actions are at least 44 px; desktop intake resolves to two columns.
- T4: not required because no prompt/model/ranking behavior changed.
- T5: not available; F04 is not labeled production-ready.

## Preliminary harness failures

No failed run was silently skipped. Before the final 28/28 result:

1. A preliminary run recorded 3 passes/22 failures because the new harness generated project request IDs containing spaces, which the existing server correctly rejected. Only the harness input was changed.
2. A second preliminary run recorded 22 passes/3 failures because corrupt DOCX was correctly accepted for background parsing while the harness expected immediate rejection; that incorrect expectation also shifted subsequent queued jobs. Only the test sequencing/expectation changed.
3. The first concurrent duplicate attempt stopped after five early passes because the child PowerShell job lacked the `WebRequestSession` type. Cookie-based child requests replaced that harness-only dependency.
4. The first added current-selection race command did not start because of a PowerShell array/pipeline parse error. The harness expression was split into two explicit bodies before execution.

The implementation was unchanged for these harness corrections. The current-source race hardening was tested independently after its regression case was added. The final declared suite then passed 28/28.

## Database and migration

- Migration: `database/migrations/20260824_phase8_guideline_center.sql`
- Migration SHA-256: `1DFD50B326C43D31733FFDFDE915902099D0ECFD6C3F11D141510CBE38071709`
- Added `campaign_guidelines`, `guideline_versions`, and `guideline_ingest_requests`.
- Added exact `guideline_version_id`, lease token/expiry, heartbeat timestamps, and maximum attempts to `processing_jobs`.
- Added `guideline_document`, `guideline_source`, and `guideline_extract` lookup values.
- Migration applied once and reran with `applied: []`.

## Files changed

- Database: `database/schema.sql`, `database/seed.sql`, `database/migrations/20260824_phase8_guideline_center.sql`.
- Worker: `worker/guideline_documents.py`, `worker/takeclipps_worker.py`, `worker/requirements.txt`.
- Backend: `web/src/bootstrap.php`, `web/src/GuidelineService.php`, `web/public/api/guidelines.php`, `web/public/api/jobs.php`.
- Customer UI: `web/public/index.html`, `web/public/assets/app.js`, `web/public/assets/app.css`.
- Tests: `tests/web/validate-guideline-center-slice.mjs`, `tests/unit/test_guideline_documents.py`, `tests/component/test_guideline_document_fixtures.py`, `tests/integration/guideline-center-slice.ps1`.
- Frozen fixtures: `tests/fixtures/guidelines/generate_fixtures.py`, `manifest.json`, and its 12 PDF/DOCX/TXT/Markdown/invalid fixture files.
- Product records: `docs/product/FEATURE_CATALOG.md`, `BASELINE_IMPLEMENTATION_AUDIT.md`, `IMPLEMENTATION_ROADMAP.md`, `DECISION_LOG.md`.
- Evidence: this `qa/runs/20260824-f04-guideline-center/` package, including the pre-slice database dump and browser captures.

## Feature status

- **F04 — implemented:** all functional cases and required local T0-T3 gates pass.
- **F37 — partial:** exact guideline document context now passes, but publication context still depends on F55.
- **F58 — partial:** F04 intake has request idempotency, bounded document leases, duplicate safety and expired-lease recovery. Complete cancellation, periodic cross-job heartbeats, automatic retry/backoff policy, general resume/recovery, dead-letter handling, load and chaos evidence remain.

## Remaining boundaries

- No semantic campaign-rule extraction, proposed-rule review, confirmation, conflict resolution, or enforcement (F05-F07).
- No publication-context integration (F55), no T5 staging/security/load/chaos proof, and no production release claim.
- MVP limits are fixed at 10 MiB per file, 512 KiB pasted text, 100 PDF pages, deterministic UTF-8 TXT/Markdown, and safe bounded DOCX archive/XML sizes.

## Rollback

The source rollback target is the accepted F01/F02/F03/F12 baseline at `qa/runs/20260824-f01-f02-f03-project-management/REPORT.md`. The database rollback image is `database-pre-slice.sql`, SHA-256 `0A42BCDFB9ECF92E9DB7B4A52A3A0B2CA1A643DCA3E721CE7CBDCEA48F7D0572`. See `ROLLBACK_TARGET.md` before any destructive restore.

## Recommended next slice

**F05 — AI Campaign Rule Extraction**, with only its directly required F37/F58 support. It is dependency-complete now that F04 provides authorized, deterministic, immutable current-source text. F05 must keep proposed rules separate from F06 user confirmation.
