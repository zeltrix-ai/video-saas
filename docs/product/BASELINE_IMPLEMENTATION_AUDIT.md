# Baseline implementation audit

This audit records the evidence used for the catalog's initial `partial` and `missing` statuses on 2026-08-23. It is not a substitute for inspecting current source before a change.

## Proven local vertical slice

The saved live-pipeline run passed upload-to-playable-result, existing unit/component/static checks, and a real local Qwen structured candidate. The run explicitly says not to treat the result as a T4-quality model release and states that subjective quality still needs a frozen multi-niche corpus and paired human review. See [live pipeline report](../../qa/runs/20260823-020500-xampp-live-pipeline/REPORT.md).

The latest confirmed-problem run reports 72/72 API checks, 26/26 Python unit/component checks, 11/11 targeted static checks, 17/17 foundation/PWA checks, and 28/28 PHP lint checks. See [confirmed problem fixes](../../qa/runs/20260823-confirmed-problem-fixes/REPORT.md).

## Evidence by product area

| Area | Current evidence | Material gap represented by the specifications |
|---|---|---|
| Upload/project creation | [Upload API](../../web/public/api/uploads.php) validates and stores a video and creates project associations. | Approved create-empty/add-to-existing and robust multi-video workflow are incomplete (F01-F03). |
| Multi-video scoping | Database `project_assets` can associate multiple assets, but [worker source selection](../../worker/takeclipps_worker.py) lines 169-181 selects the first primary source ordered by sort order. | Exact selected `video_id` must flow through every job; first-source fallback must be removed (F02, F37). |
| Clip quantity | [Generation API](../../web/public/api/generations.php) line 18 defaults to four and allows up to six; [web UI](../../web/public/assets/app.js) line 471 submits four. | Approved behavior is per-video Up to 3 default, five maximum, and fewer on quality failure (F12, F42). |
| Transcription | [Worker](../../worker/takeclipps_worker.py) lines 191-285 uses faster-whisper and stores timed transcript data. | Active default is `small.en`; diarization, multilingual gates, corrections, and complete search/selection UX are missing (F08, F10, F11, F50). |
| Structural/media understanding | [Worker](../../worker/takeclipps_worker.py) contains scene/silence analysis and source-text presence checks. | Complete Video Map, OCR regions, screenshare/active-speaker intelligence, and dense multimodal evidence are incomplete (F08, F09, F51, F53). |
| Qwen candidate discovery | [Worker](../../worker/takeclipps_worker.py) lines 718-769 requests schema-constrained grounded candidates from `qwen3-vl:2b-instruct`. | Visual input currently samples two frames at 25% and 75%; full visual/audio evidence and T4 quality are unproven (F09, F13, F38, F40). |
| Grounding validation | [Worker](../../worker/takeclipps_worker.py) lines 797-828 bounds timestamps and requires transcript evidence for speech candidates. | Visual-only evidence, explicit confidence, quality thresholds, abstention, and full constraints remain incomplete (F09, F14, F42). |
| Ranking | [Worker](../../worker/takeclipps_worker.py) lines 831-855 records seven dimensions. | Several values are length heuristics or constants; calibration and human outcome validation are missing (F15, F41, F56). |
| Boundaries/captions | [Edit API](../../web/public/api/edits.php), caption helpers, and worker rendering support corrected cues, intervals, placement, and versions. | Full transcript/timeline boundary UX, style library, locks, undo, and receipts are incomplete (F17, F18, F20, F45, F46). |
| Reframing/layout | [Worker](../../worker/takeclipps_worker.py) detects Haar-cascade faces and renders a 720x1280 crop; only that validated preset is accepted. | Segment-aware layouts, active-speaker/screenshare handling, platform variants, and diversity are missing/incomplete (F21, F26, F34, F35, F39, F51). |
| Audio/music | [Worker](../../worker/takeclipps_worker.py) implements audio decoding, beat detection, accents, music mixing, and render storage. | Complete manual/chat control, richer QA, and platform/recipe integration remain incomplete (F24, F28, F43). |
| Comments/approvals | [Comments API](../../web/public/api/comments.php), [approvals API](../../web/public/api/approvals.php), notifications, roles, and workspace tables exist. | Exact-version client review, secure share flow, comparison, approval invalidation, and mobile completeness remain incomplete (F29, F54, F59). |
| Feedback/learning | [Feedback API](../../web/public/api/feedback.php) records events/preferences with consent checks; the schema includes performance and training lineage. | Platform outcome ingestion, controlled experiments, frozen evaluation, and champion/challenger promotion are incomplete (F30, F40, F56, F57). |
| Jobs | [Jobs API](../../web/public/api/jobs.php) and worker queue expose stage/progress and job execution. | Idempotency, leases/heartbeats, cancellation, bounded retries, resume, dead-letter/review routing, and load/chaos proof remain incomplete (F47, F58). |
| Render QA | [Worker](../../worker/takeclipps_worker.py) probes rendered files, verifies dimensions, samples frames, and detects source-text presence. | Complete ClipGuard orchestration, semantic checks, typed findings, bounded repair, and fail-closed Ready state remain incomplete (F27, F33, F43, F44). |
| Product chat/guidelines | No complete guideline-document or contextual edit-chat workflow was found in the inspected APIs, worker, or web application. | F04-F07 and F31-F32 are missing, not partial merely because general project/policy tables exist. |

## Baseline rule for future audits

Before changing a catalog status, cite the current implementation and the saved QA run that proves every acceptance case. If source has changed since this audit, treat this document as historical evidence and update it with a dated addendum rather than silently rewriting the baseline.

## 2026-08-23 addendum — first exact-video slice

The historical rows above describe the pre-slice baseline. The implementation and evidence in
[`qa/runs/20260823-f02-f12-f37-f58-slice`](../../qa/runs/20260823-f02-f12-f37-f58-slice/REPORT.md)
supersede their multi-video, clip-quantity, and exact-context observations:

- `project_videos` now provides immutable per-project video identities. Authorized add, select, rename, reorder, archive, and exact-video generation were exercised with three videos in one project.
- Relevant generation, analysis, candidate, edit, render, and processing-job paths carry the server-validated `video_id`; the worker no longer resolves a project source with a first-primary `LIMIT 1` fallback.
- Clip quantity is stored per video, defaults to 3, is capped at 5, warns above 3, and is treated as a ceiling. The frozen silent input produced fewer results without padding.
- Generation request identity, attempts, progress, and failure scope are implemented for this slice. F58 remains partial because its broader lease, heartbeat, cancellation, retry/backoff, resume, dead-letter, and T5 requirements are not complete.

F12 meets its complete acceptance contract and T0-T3 evidence requirements. F02 and F37 remain partial pending the wider acceptance and T5 cases recorded in their specifications.

## 2026-08-24 addendum — project-management slice

The implementation and evidence in
[`qa/runs/20260824-f01-f02-f03-project-management`](../../qa/runs/20260824-f01-f02-f03-project-management/REPORT.md)
supersede the historical upload, project-management, and defaults observations above:

- Empty projects, create-with-upload, and add-to-existing-project paths are authorized and idempotent. Completed retries reuse the exact project, asset, and video; malformed media fails before analysis.
- Projects expose immutable video identities with independent selection, rename, reorder, clip ceiling, archive, settings, jobs, and explicit batch child contexts. Optimistic revision checks cover reorder/default conflicts, and local parallel tests cover create/upload and batch/archive races.
- Typed project defaults resolve with per-video overrides. The UI labels `Inherited` and `Overridden`, reset resolves the current default, and each generation run stores an immutable resolved-settings snapshot.
- A browser account-switch regression found stale local selected-project state; the client now clears project, video, job, and settings context whenever the authenticated user changes.
- The accepted F12 default-three, maximum-five, warning, and quality-ceiling behavior remains green.

F01, F02, and F03 meet their functional acceptance contracts and required T0-T3 evidence gates and are `implemented`, not `production-ready`. No T5 staging environment was available. F37 remains `partial` because exact publication context depends on F55; F58 remains `partial` for cancellation, leases/heartbeats, retry/backoff, resume/recovery, dead-letter handling, and load/chaos evidence.

## 2026-08-24 addendum — Campaign Guideline Center

The implementation and evidence in
[`qa/runs/20260824-f04-guideline-center`](../../qa/runs/20260824-f04-guideline-center/REPORT.md)
supersede the historical guideline observation above:

- Authorized project members can upload PDF, DOCX, TXT, or Markdown up to 10 MiB, or paste up to 512 KiB of text. Viewer/reviewer access is read-only; owner/admin/editor roles manage sources.
- Original file assets, immutable version metadata, source and extracted-text checksums, uploader/timestamps, deterministic parser version, status, and one exact current-source pointer are stored and displayed.
- Corrupt, encrypted, empty, oversized, unsupported, unreadable, or context-mismatched inputs fail closed and cannot become current. Embedded document instructions remain escaped untrusted data.
- Intake is request-idempotent under concurrent duplicates. Each document job stores exact workspace/project/guideline-version/requester context and uses a bounded lease; an expired lease is safely reclaimed without creating another version.
- Source selection is explicitly separate from AI rule extraction, confirmation, and enforcement. F05 and F06 were not started.

F04 meets its full functional contract and required local T0-T3 evidence and is `implemented`, not `production-ready`; no T5 staging evidence exists. F37 remains `partial` for F55 publication context. F58 remains `partial` because document-specific lease recovery does not implement its full cross-job cancellation, heartbeat, backoff, resume, dead-letter, load, and chaos contract.

## 2026-08-24 addendum — Frozen Multi-Niche Evaluation System

The implementation and evidence in
[`qa/runs/20260824-f40-frozen-evaluation`](../../qa/runs/20260824-f40-frozen-evaluation/REPORT.md)
supersede the historical F40 observation above:

- D020 removes only F48 as an F40 implementation prerequisite and leaves all
  functional/acceptance requirements intact. The canonical validator proves the
  complete 59-feature dependency graph is acyclic.
- F40 v1 freezes six repository-owned CC0 synthetic MP4 sources and labels by
  hash across niche, language, duration, media type, speaker count, aspect
  ratio, audio/visual difficulty, no-good, and train/validation/test axes.
- The executable evaluator verifies manifest locks, provenance, customer-data
  governance, safe paths, source/creator/media split isolation, training
  leakage, coverage, label bounds, file hashes, and actual ffprobe facts.
- Two complete runs preserve the same manifest identity and emit versioned
  overall/per-slice correctness, latency, peak-memory, cost, failure, lineage,
  and comparison artifacts. Subjective comparisons fail closed without two
  distinct completed blinded human reviews.

F40 meets its functional contract and required local T0-T3 evidence and is
`implemented`, not `evaluated` or `production-ready`. The v1 technical corpus
does not itself establish Qwen, ClipRank, caption, reframe, or subjective clip
quality; those changes require new legally usable frozen versions and the
affected T4 human/offline gates.

## 2026-08-24 addendum — Measurable Quality Release Gates

The implementation and evidence in
[`qa/runs/20260824-f41-quality-release-gates`](../../qa/runs/20260824-f41-quality-release-gates/REPORT.md)
supersede the historical F41 observation above:

- A hash-locked v1 registry names metric, comparator/threshold, slice, evidence
  artifact, owner, criticality, and rollback requirement for every gate.
- Strict evidence envelopes verify repository-contained artifact and rollback
  hashes, registry/manifest identity, predeclared threshold time ordering,
  required T0-T6 tiers by target status/change type, and paired human review
  when subjective evidence is required.
- Critical regressions block independently of average score. Promotion
  decisions preserve the complete quality, failure-slice, latency, memory, and
  cost report and require an allowlisted human role.
- Immutable evidence-index versions deterministically prevent catalog status
  from exceeding verified evidence. A real post-registry F40 run passed all
  seven declared gates and produced an auditable F41 decision.

F41 meets its complete functional contract and required local T0-T3 evidence
and is `implemented`, not `evaluated` or `production-ready`. No T5 staging or
T6 canary evidence exists. F58 is the next dependency-complete Phase 0 slice.

## 2026-08-24 addendum — Reliable Job Management

The implementation and evidence in
[`qa/runs/20260824-f58-reliable-job-management`](../../qa/runs/20260824-f58-reliable-job-management/REPORT.md)
supersede the historical F58 observations above:

- Generate, render, and guideline extraction use the same allowlisted,
  server-owned job policy. Every stage declares completed-work progress, retry
  safety, checkpoint behavior, timeout, attempt limit, cancellation behavior,
  and deterministic resource limits.
- Claims are transactional and concurrency-safe. Every claim receives an
  opaque lease, worker identity, heartbeat, attempt record, and audit event;
  stale workers cannot update stages or commit terminal state.
- Expired leases are reclaimed only where retry-safe. Transient failures use
  deterministic capped backoff; exhaustion routes to dead letter, while unsafe
  or uncertain states can route to human review.
- Queued cancellation is immediate; running cancellation is cooperative at
  lease-guarded checkpoints. Cancelled work cannot later commit generation,
  render, guideline, or publication child state.
- Authorized reconnect exposes exact immutable project/video/guideline/request
  context, authoritative stage/progress/checkpoint, lease health, attempts,
  typed errors, and only policy-permitted actions.

F58 meets its complete functional contract and required local T0-T3 evidence
and is `implemented`, not `production-ready`. T5 staging concurrency/load/chaos
and T6 canary execution are unavailable. F37 remains `partial` for its explicit
future F55 publication-context integration.

## 2026-08-24 addendum — Complete Edit History and Undo

The implementation and evidence in
[`qa/runs/20260824-f45-edit-history-undo`](../../qa/runs/20260824-f45-edit-history-undo/REPORT.md)
supersede the historical F45 observation above. Committed manual, chat,
regeneration, repair, undo, and restore operations now append immutable edit
versions with exact authorized F37 core context, parent lineage, actor/request
source, affected and preserved properties, locks, component versions, and QA
references. UI autosaves remain separate drafts. Stale-parent writes and
cross-project/video/version access fail closed, and an undo is itself undoable.

F45 meets its complete functional contract and required local T0-T3 evidence
and is `implemented`, not `production-ready`. T5 concurrent-user staging and a
documented T6 canary execution are unavailable. F37 remains `partial` for the
F55 publication-context extension; F58 remains `implemented` at T0-T3.

## 2026-08-24 addendum — Monitoring, Versioning, and Rollback

The implementation and evidence in
[`qa/runs/20260824-f48-monitoring-versioning-rollback`](../../qa/runs/20260824-f48-monitoring-versioning-rollback/REPORT.md)
supersede the historical F48 observation above. New generation work resolves
one authoritative workspace release pointer and captures an immutable release
snapshot that is propagated through processing jobs, generation runs, edit
versions, and render jobs. The registry records exact versions or explicit
unavailable/not-applicable reasons without inventing provenance. Structured
telemetry is allowlisted and retention-bound, alerts require both failure-rate
and distinct-input thresholds, and every authorized promotion, pause, recovery,
or rollback is idempotent, pointer-locked, and append-only audited.

F48 meets its complete functional contract and required local T0-T3 evidence
and is `implemented`, not `production-ready`. T5 multi-user alert/rollback
drills and T6 canary execution are unavailable. F37 remains `partial` for its
F55 publication-context extension; F45 and F58 remain `implemented` at T0-T3.

## 2026-08-24 addendum — Structured plans and specialist pipeline

The implementation and evidence in
[`qa/runs/20260824-f36-f38-specialist-plan-foundation`](../../qa/runs/20260824-f36-f38-specialist-plan-foundation/REPORT.md)
supersede the historical F36 and F38 observations. Model proposals are parsed
as untrusted data and rebound to server-owned exact context before strict
allowlist, authorization, bounds, lock, policy, compatibility, version,
confirmation, and idempotency checks. Successful execution appends an F45 edit
version and preserves F48 lineage; rejected plans have zero side effects.

The worker now executes eleven typed specialist stages with declared schemas,
versions, timeouts, retry and cancellation policy, resource profiles,
checkpoint contracts, failure behavior, and exact scoped cache identities.
Required failures block downstream claims; optional failures and missing
modalities remain visible. F36 and F38 meet their complete functional contracts
at T0-T3 and are `implemented`. Technical T4 evidence uses a declared fake and
does not establish Qwen quality. T5/T6 remain unavailable.

## 2026-08-24 addendum — AI campaign rule extraction

The implementation and evidence in
[`qa/runs/20260824-f05-ai-campaign-rule-extraction`](../../qa/runs/20260824-f05-ai-campaign-rule-extraction/REPORT.md)
supersede the historical F05 observation. Authorized users can start an
immutable proposal batch from one exact readable F04 guideline version. The
worker uses the pinned real Qwen revision through typed specialist stages,
validates all model output against the versioned proposal schema and stored
anchors, records exact F37/F48/F58 lineage, and never creates an enforceable
rule. The UI exposes category, wording, applicability, evidence, confidence,
uncertainty, inference, conflicts, authoritative status, retry, and cancel.

F05 meets its complete functional contract at T0-T3 and is `implemented`.
Frozen real-model T4 automatic gates pass, but independent human review is
pending, so it is not `evaluated`. F07 conflict resolution remains
unimplemented; T5/T6 remain unavailable.

## 2026-08-24 addendum — User-confirmed campaign rules

The implementation and evidence in
[`qa/runs/20260824-f06-user-confirmation-campaign-rules`](../../qa/runs/20260824-f06-user-confirmation-campaign-rules/REPORT.md)
supersede the historical F06 observation. F05 proposals remain immutable and
non-enforceable. Authorized users may save distinct review drafts, but only an
explicit confirmation transaction can create and activate an immutable rule
version. The transaction rejects incomplete reviews, unresolved material
uncertainty, stale active pointers, duplicate/conflicting request identities,
unauthorized roles, and cross-context references before activation. Rejected
items remain auditable and unenforced; edited rules preserve proposal and
source-anchor lineage. New generation runs, setting snapshots, and processing
jobs freeze the exact active confirmed version.

F06 meets its complete functional contract at T0-T3 and is `implemented`, not
production-ready. T5 concurrent-user staging/security evidence and T6 canary
execution remain unavailable. F05's independent human T4 review is still
pending and is tracked separately from F06's deterministic confirmation
contract.

## 2026-08-24 addendum — Guideline conflicts and versioning

The implementation and evidence in
[`qa/runs/20260824-f07-guideline-conflicts-versioning`](../../qa/runs/20260824-f07-guideline-conflicts-versioning/REPORT.md)
supersede the historical F07 observation. D022 provides an inspectable
specificity policy of project, platform, video, then clip. Deterministic scans
classify duplicates, equal-scope material contradictions, numeric/duration
incompatibility, matching scope overrides, and version changes. Blocking
conflicts prevent activation. Only an authorized user's explicit resolution
creates an immutable child version and moves the optimistic active pointer;
stale, concurrent, duplicate, and cross-context requests fail closed or replay
idempotently as appropriate.

F07 meets its complete functional contract at T0-T3 and is `implemented`.
Historical generation work retains its exact governing version. Revalidation
is explicit and append-only; semantic compliance remains deferred to F27 and
is therefore labeled `needs_review`. T4 evaluation, T5 staging, and T6 canary
execution remain unavailable.
