# System architecture contract

## Central execution rule

User or system intent
→ immutable context envelope
→ model-generated structured proposal
→ schema, authorization, bounds, lock, and policy validation
→ deterministic execution plan
→ versioned edit state
→ private render
→ ClipGuard
→ Ready, Needs review, or Failed.

Models do not execute SQL, shell commands, paths, URLs, FFmpeg arguments, filter graphs, or storage operations.

## Required bounded contexts

### Project and video context

Owns projects, videos, selection, project defaults, video overrides, campaign version, and permissions. A project may contain several videos, but an analysis or edit job always targets one exact video unless a separately specified batch coordinator creates one job per video.

### Media intelligence

Owns probe metadata, ASR, word timing, diarization, speakers, scenes, OCR/text regions, faces/objects, screenshares, audio events, and the versioned Video Map.

### Campaign rules

Owns guideline source files, extracted proposals, source references, user confirmation, conflicts, severity, versions, and compliance results.

The implemented F05 proposal boundary freezes one readable F04 guideline
version, deterministic extracted-text checksum, release snapshot, and exact
server-owned context before typed F38/F58 processing. Qwen receives delimited
untrusted document anchors and returns only an untrusted proposal object.
Application validators enforce allowed categories, predicates, operators,
actions, evidence matches, uncertainty, conflicts, counts, versions, and
identity isolation before append-only proposal storage. These proposals never
become active by themselves. The implemented F06 control plane stores mutable
per-user review drafts separately, then atomically creates an immutable final
rule version and moves one optimistic, authorized active pointer. Accepted,
edited, rejected, inferred, uncertain, and source evidence states remain
auditable; unresolved material uncertainty blocks activation. Generation,
settings, and processing jobs snapshot the exact active confirmed version.

### Candidate discovery and ranking

Owns directed constraints, internal pool generation, grounding, boundary refinement, coverage/deduplication, quality thresholds, abstention, scores, and evidence.

### Edit control plane

Owns chat interpretation, manual actions, locks, versioned `EditPlan` schemas, permission/confirmation modes, change receipts, undo, and failure routing.

The implemented F36 boundary accepts only an untrusted proposal schema. The
server binds the applicable F37 core identities, validates authorization,
relationships, bounds, versions, locks, policy, compatibility, confirmation,
and idempotency, then compiles only application-owned operations. Successful
commits append F45 history and retain F48 lineage; rejection precedes all side
effects.

### Specialist processing pipeline

The implemented F38 pipeline owns eleven typed stages: probe, preprocessing,
transcription, optional diarization, optional visual analysis, evidence
normalization, Qwen synthesis, candidate ranking, F36 planning, deterministic
rendering, and QA handoff. Every stage declares schemas, component/model
lineage, timeout, retry/cancellation/attempt/checkpoint/resource policy,
required/optional failure behavior, and a versioned exact-context cache key.
F58 remains the sole job authority. Missing evidence stays unavailable or
partial and required failure blocks unsupported downstream claims.

### Creative library and renderer

Owns approved layouts, templates, filters, captions, B-roll placements, audio behavior, brand elements, platform presets, deterministic render planning, and output artifacts. Qwen has no private or hidden templates.

### Quality system

Owns frozen evaluation manifests, release gates, private render inspection, typed failures, bounded repair, human-review routing, promotion, monitoring, and rollback.

### Review, publishing, and learning

Owns versions, comparisons, comments, approvals, connected social destinations, schedules, publication facts, authorized performance snapshots, variants, and gated preference/ranker learning.

### Core and publication context boundary

Under D021, verified F37 core context freezes applicable workspace/account,
project, video, clip, guideline/version, chat, job/generation request,
edit/artifact version, and settings/policy identities for non-publication work.
F55 extends that same envelope for publication with the connected platform,
authorized destination, approved Ready artifact and exact clip version,
post/schedule identity, calendar time/timezone, publication idempotency identity,
and cancellation/reschedule context. The deferred extension keeps F37 Partial;
it does not make core identity mutable or optional.

## Context envelope

Every AI or media action must receive an immutable server-created envelope containing the applicable fields:

```json
{
  "schema_version": "context-envelope.v1",
  "workspace_id": 0,
  "user_id": 0,
  "project_id": 0,
  "video_id": 0,
  "clip_candidate_id": null,
  "edit_version_id": null,
  "transcript_version_id": null,
  "video_map_version_id": null,
  "guideline_version_id": null,
  "creative_library_version_id": null,
  "locks": [],
  "request_id": "stable-idempotency-key"
}
```

The server derives identity and ownership. The model cannot select or rewrite these identifiers.

## Edit plan boundary

The model may propose only allowlisted action types, for example:

- `select_source_range`
- `change_layout`
- `set_visual_focus`
- `set_caption_style`
- `replace_caption_text`
- `set_hook_variant`
- `insert_approved_b_roll`
- `set_music_mix`
- `set_brand_element`
- `set_platform_preset`
- `create_variant`

Every action has a versioned JSON schema, typed arguments, affected interval, required permission, preserved properties, and validation rules. Unsupported intent returns a typed limitation; it never degrades into arbitrary commands.

## Validation order

1. Parse and schema validation.
2. Authentication and workspace ownership.
3. Exact project/video/clip relationship.
4. Media timestamp and asset bounds.
5. User locks and preserved-property invariants.
6. Confirmed campaign rules.
7. Creative-library and renderer compatibility.
8. Idempotency and current-version checks.
9. Cost/attempt limits and confirmation requirements.

Failure at any stage closes the operation before side effects.

## Campaign-rule conflict and version boundary

D022 is an application-owned versioned policy:
`project < platform < video < clip`. Specificity applies only to overlapping
rules for the same exact target context and governed subject, predicate, or
constraint. Equal-specificity contradictions remain blocking; recency,
category order, confidence, and model output cannot choose precedence.

Conflict scans, conflicts, user resolutions, resolution decisions, and
revalidation results are immutable records with exact workspace, project,
campaign, guideline, confirmed-rule, generation/clip/edit, actor, policy, and
request identity where applicable. Activation uses an optimistic authoritative
pointer. Resolution creates a child version and never mutates the parent.
Revalidation appends a result against a selected version and preserves the
original governing result. AI explanations are untrusted display data and
cannot change activation eligibility or state.

## Job state contract

`queued`
→ `analyzing` or `planning`
→ `executing`
→ `rendering`
→ `qa_checking`
→ `ready`.

Alternative terminal or intervention states are `cancelled`, `needs_review`,
`dead_lettered`, and `failed`. Retryable failures retain a versioned typed
checkpoint. Generate, render, and guideline workers claim atomically with an
opaque lease, worker identity, heartbeat, timeout, attempt limit, cancellation
mode, and resource policy. Stage/progress updates require the active lease,
progress represents completed work and never decreases, and every transition
is appended to job/attempt audit. Expired retry-safe leases may be reclaimed;
unsafe or exhausted work fails closed to review/dead-letter state. State
changes are validated transitions, not arbitrary strings.

## Quality and repair boundary

ClipGuard returns typed results such as `decode_failure`, `frozen_frames`, `caption_alignment`, `caption_collision`, `speaker_reframe`, `audio_peak`, `grounding`, or `campaign_violation`. Only failures with an allowlisted deterministic repair strategy may enter automatic repair. The maximum attempt count is stored on the job. Critical or uncertain semantic failures route to human review.

## Versioning and reproducibility

Every candidate, edit, render, compliance result, QA result, and publication must identify the relevant source, transcript, Video Map, guideline, prompt, model, schema, creative library, renderer, and policy versions. Production promotion always retains a rollback target.

### Release registry and monitoring boundary

Promoted component versions are immutable and belong to approved release
bundles. One authoritative, optimistically locked workspace release pointer
selects the bundle for new work. The server captures that selection as an
immutable release snapshot before enqueueing work; generation, edit, render,
and historical artifacts continue to reference that snapshot after a later
promotion or rollback. Missing version information is recorded as explicitly
unavailable or not applicable, never synthesized.

Telemetry uses a versioned allowlist and excludes source text, transcripts,
paths, URLs, commands, SQL, and other sensitive payloads by default. Alert
classification combines event count, failure rate, and distinct-input count.
Promotion, pause, recovery, and rollback require deterministic authorization,
idempotency, optimistic concurrency, a known rollback target, and immutable
audit evidence. AI may summarize incidents but cannot perform these controls.

## Feedback and learning boundary

F30, F54, and F56 share the contract in
`FEEDBACK_AND_LEARNING_CONTRACT.md`. Product feedback, clip reactions,
collaborative review, and attributed platform outcomes remain typed and
distinguishable. The server owns submitter and target identity, and every
targeted record points to exact F37 context and an immutable applicable
version.

Immediate effects are limited to transparent, reversible user/workspace
preferences. Shared improvement is an offline, consented, provenance-linked
curation and evaluation process. Model output cannot grant consent, mark its
own example eligible, alter a frozen dataset, approve a release, or bypass F40,
F41, and F48 promotion and rollback controls. Raw feedback never causes online
self-training.

## Existing implementation boundary

The current repository is a local MVP, not proof of this complete architecture. It already contains useful normalized tables and partial worker stages, but current source selection, English ASR, limited visual sampling, heuristic scoring, a single vertical preset, and incomplete T4 evaluation must be treated as baseline constraints rather than the target design.
