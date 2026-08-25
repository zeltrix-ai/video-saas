# Dependency-ordered implementation roadmap

The roadmap contains every retained feature exactly once. A phase may be split into smaller vertical slices. Do not start a dependent feature merely because its UI can be mocked.

## Phase 0 — Control plane and evidence foundation

Dependency bootstrap order approved by D020 and refined by D021:
F40 → F41 → F58 → verified F37 core → F45 → F48 → F36/F38. F40 has no
feature-number prerequisite; its own lineage, reproducibility, evidence, and
rollback requirements remain mandatory.

- F40 Frozen Multi-Niche Evaluation System
- F41 Measurable Quality Release Gates
- F58 Reliable Job Management
- F37 Exact Project-Video-Clip Context
- F45 Complete Edit History and Undo
- F48 Monitoring, Versioning, and Rollback
- F36 Structured AI Edit Plan Engine
- F39 Versioned Creative Library
- F38 Specialized Processing Pipeline

Exit condition: identity, schemas, versions, job states, evaluation manifests, release gates, and rollback targets exist before broad AI autonomy is introduced.

## Phase 1 — Correct multi-video project foundation

- F01 Project Creation and Video Upload
- F02 Multi-Video Project Manager
- F03 Project Defaults and Video Overrides
- F12 Per-Video Clip Quantity

Exit condition: three videos can live in one project; the selected video is carried through every job; each video can inherit or override settings; clip count defaults to Up to 3 and cannot exceed 5 in the MVP.

## Phase 2 — Campaign and video understanding

- F04 Campaign Guideline Center
- F05 AI Campaign Rule Extraction
- F06 User Confirmation of Campaign Rules
- F07 Guideline Conflicts and Versioning
- F08 AI Video Map
- F09 Grounded Video Understanding
- F51 Multi-Speaker and Screenshare Intelligence
- F11 Speaker Management
- F50 Multilingual Clipping System
- F53 Existing Caption and Text Detection
- F10 Searchable Transcript to Clip

Exit condition: confirmed campaign rules and a versioned, searchable, multilingual Video Map reliably describe the selected video and its speakers, screenshares, scenes, audio, and existing text.

## Phase 3 — Quality-first discovery and selection control

- F13 Quality-First Candidate Generation
- F14 Directed Discovery Constraints
- F15 Ranked Candidates with Evidence
- F17 Exact Boundary Control
- F18 Lock and Regenerate
- F19 Opening Lab for Grounded Hooks
- F47 Failure Reporting and Human Review
- F52 Content Coverage and Duplicate Prevention
- F42 Quality-Gated Results and Abstention
- F16 Find More from Cached Video Map

Exit condition: the system returns a small, distinct, grounded set; respects Must/Prefer/Avoid/Never and locks; explains evidence; supports cached continuation; and abstains safely.

## Phase 4 — Creative editing and conversational control

- F35 User-Accessible Creative Library
- F20 Caption Editor
- F21 Visual Focus and Layout Control
- F22 Pacing Cleanup
- F23 B-Roll and Supporting Media
- F24 Audio and Music Control
- F25 Brand and CTA Control
- F26 Platform-Specific Versions
- F28 Clip Recipes
- F31 Context-Aware Video Chat
- F46 Change Receipts
- F32 Conversational Troubleshooting and Intent-to-Edit
- F34 Adaptive Portrayal and Layout Diversity

Exit condition: chat and manual controls operate on the same versioned edit state; creative options are visible and governed; changes are scoped, reversible, diverse, and explained.

## Phase 5 — Compliance, ClipGuard, repair, and release

- F27 Campaign Compliance Verification
- F33 ClipGuard Automated Test-Run Engine
- F43 Advanced Technical and Semantic ClipGuard
- F44 Bounded Automatic Repair
- F49 Staged Release System

Exit condition: no clip becomes Ready without required technical, semantic, and campaign gates; repair is bounded; unresolved outputs are withheld; promotion follows T0-T6 evidence.

## Phase 6 — Review, distribution, experiments, and mobile

- F29 Review and Version Comparison
- F30 Export, Publishing, and Learning
- F54 Team and Client Review
- F55 Social Publishing and Content Calendar
- F56 Performance Analytics and Learning Loop
- F57 A/B Clip Variants
- F59 Mobile-Responsive Review and Approval

Exit condition: authorized teams can compare, approve, export or schedule exact versions, review on mobile, and evaluate controlled variants against attributed outcomes.

## First recommended vertical slice

F37 + F02 + F12 + the necessary portion of F58:

Selected video
→ generation job stores `video_id`
→ worker loads that exact video
→ per-video count defaults to 3 and caps at 5
→ progress and retry remain correct
→ regression proves that video A and video B in one project never cross.

This slice removes the highest-risk context ambiguity before chat, guidelines, or selective editing are built.

Implementation note (2026-08-23): the dependency-complete T0-T3 portion of this slice is implemented and evidenced under `qa/runs/20260823-f02-f12-f37-f58-slice`. F12 is implemented. F02, F37, and F58 remain partial for the outstanding batch/publication and T5 reliability cases documented in their individual specifications; this note does not authorize starting the next slice.

Project-management continuation (2026-08-24): F01, F02, and F03 now pass their functional T0-T3 contracts under `qa/runs/20260824-f01-f02-f03-project-management`. F12 remains implemented. F37 remains partial only for future publication-context integration (F55), and F58 remains partial for its complete reliability contract. T5 was not available, so none of these changes are labeled production-ready.

Campaign-guideline continuation (2026-08-24): F04 now passes its complete deterministic document-intake, immutable-version, authorization, exact-context, duplicate-idempotency, interrupted-job recovery, and responsive UI contract through T0-T3 under `qa/runs/20260824-f04-guideline-center`. F05/F06 semantic rule extraction and confirmation were deliberately not started. F37 remains partial for future F55 publication context, and F58 remains partial beyond the document-job reliability portion. No T5 staging evidence was available.

Dependency correction (2026-08-24): D020 removes only F48 as an
implementation prerequisite of F40, resolving the Phase 0 bootstrap cycle while
preserving every functional and acceptance requirement. The intended executable
order is F40 → F41 → F58 → F37 → F45 → F48 → F36/F38 → F05.

F40 continuation (2026-08-24): F40 now passes its locked-manifest,
provenance/coverage, source-and-creator split, training-leakage, real-media
probe, repeat-run identity, slice/resource/cost comparison, and subjective
human-review gate contract through T0-T3 under
`qa/runs/20260824-f40-frozen-evaluation`. It is implemented but not evaluated
for Qwen/ClipRank subjective quality and not production-ready. Do not begin F05;
the next dependency-complete slice is F41.

F41 continuation (2026-08-24): F41 now passes a frozen product-wide gate
registry, strict evidence envelopes, hard critical-regression precedence,
required report dimensions, artifact and rollback hash checks, authorized human
decision records, catalog tier ceilings, and a real post-registry F40-to-F41
decision through T0-T3 under `qa/runs/20260824-f41-quality-release-gates`.
It is implemented, not evaluated or production-ready. F58 is now the next
dependency-complete Phase 0 slice and was not started here.

F58 continuation (2026-08-24): F58 now passes its complete functional contract
and required local T0-T3 gates under
`qa/runs/20260824-f58-reliable-job-management`. Generate, render, and guideline
jobs use one deterministic policy with atomic claims, universal leases and
heartbeats, versioned checkpoints, safe resume, bounded backoff, cancellation,
dead-letter/review routing, resource limits, exact authorized reconnect, and
append-only event plus attempt audit. It is implemented, not production-ready;
T5 staging concurrency/load/chaos and T6 canary execution are unavailable.
F37 remains partial under the explicit publication-context safeguard: its
remaining behavior must ship with F55, whose F26/F27/F30/F49/F54 dependency
chain is not yet complete.

D021 context-dependency refinement (2026-08-24): D021 resolves the dependency
cycle identified after D020 without changing any feature contract. Verified
F37 core context may satisfy non-publication dependencies; F37 remains partial
until F55 implements and verifies platform, destination, approved-artifact,
schedule/timezone, publication-idempotency, cancellation, and reschedule
context. The executable foundation order is verified F37 core + F41 + F58 →
F45 → F48 → F36/F38 → F05. F55 depends on verified F37 core and completes the
publication extension; non-publication slices must continue to regression-test
the exact core context they consume.

F45 continuation (2026-08-24): F45 now passes its complete immutable edit
lineage, actor/source, exact F37-core context, separate-draft, restore/undo,
undo-of-undo, repair/chat distinction, authorization, and optimistic-concurrency
contract through T0-T3 under `qa/runs/20260824-f45-edit-history-undo`. F45 is
implemented, not production-ready; T5 concurrent-user staging and T6 canary
execution remain unavailable. F37 remains Partial for the publication extension
owned by F55, and F58 remains Implemented at T0-T3. The next
dependency-complete foundation slice is F48; it was not started here.

F48 continuation (2026-08-24): F48 now passes its complete functional
monitoring, version-registry, release-pointer, immutable-lineage, safe telemetry,
alert classification, retention, authorization, audit, promotion, pause,
recovery, and rollback contract through T0-T3 under
`qa/runs/20260824-f48-monitoring-versioning-rollback`. Existing work retains
its frozen release snapshot while rollback changes only new work. F48 is
implemented, not production-ready; T5 staging alert/rollback drills and T6
canary execution remain unavailable. F37 stays Partial for the F55 publication
extension; F45 and F58 remain Implemented at T0-T3. The next
dependency-complete foundation slice is F36/F38; neither was started here.

F36/F38 continuation (2026-08-24): the combined foundation slice now passes
the complete F36 structured-plan and F38 specialist-pipeline functional
contracts through T0-T3 under
`qa/runs/20260824-f36-f38-specialist-plan-foundation`. The frozen F40 technical
T4 run uses a declared deterministic synthesis fake, records resource and
failure slices, and makes no real-Qwen quality claim. F36 and F38 are
implemented, not evaluated or production-ready; T5 chaos and T6 canary
evidence remain unavailable. F37 stays Partial for the F55 publication
extension. With F36 and F38 verified, F05 is the next dependency-complete
slice; it was not started here.

F05 continuation (2026-08-24): F05 now passes its complete functional rule-
proposal contract through T0-T3 under
`qa/runs/20260824-f05-ai-campaign-rule-extraction`. A pinned real
`qwen3-vl:2b-instruct` revision runs inside the typed F38/F58 pipeline; strict
server validation preserves exact F04/F37/F48 context, grounds direct evidence,
labels inference and uncertainty, exposes conflicts, rejects injection and
untrusted identity, and stores append-only idempotent proposal batches. Frozen
real-model T4 automatic gates pass, but independent human review is pending, so
F05 is implemented rather than evaluated. F06 now passes its complete
functional T0-T3 contract under
`qa/runs/20260824-f06-user-confirmation-campaign-rules`: user-authored review,
explicit uncertainty disposition, immutable confirmation versions, authorized
optimistic activation, idempotency, exact context, and frozen generation
snapshots are verified. F05's independent human T4 review remains pending, and
neither F05 nor F06 is production-ready without T5/T6. F07 remains
unimplemented and is the next dependency-complete campaign slice after fresh
dependency verification.

F07 continuation (2026-08-24): D022 records the deterministic
`project < platform < video < clip` specificity policy without changing any
other feature contract. F07 now passes its complete functional T0-T3 contract
under `qa/runs/20260824-f07-guideline-conflicts-versioning`: blocking and
advisory conflict classification, equal-scope fail-closed behavior,
authorized immutable resolution, optimistic concurrency and idempotency,
historical governing-version preservation, and append-only explicit
revalidation are verified. F05 remains implemented but not evaluated while
independent human T4 review is pending. F07 is implemented, not evaluated or
production-ready; T4-T6 remain unavailable. The next slice must be selected by
fresh dependency verification and must not infer permission to start F08.
