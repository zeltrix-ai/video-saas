# Clip SaaS product schema (3NF)

This is the implementation contract for the customer application, AI pipeline, feedback system, and model-improvement loop. MySQL DDL lives in `database/schema.sql`.

## Design rules

- Each fact is stored once. Statuses, kinds, roles, score types, and event types use lookup tables instead of repeated text.
- Many-to-many relationships use junction tables (`workspace_members`, `project_tags`, `dataset_examples`, and others).
- AI models, policies, datasets, edits, and renders are immutable or versioned. A result always points to the exact versions that produced it.
- Milliseconds are used for media timing. Scores use decimals rather than floats.
- JSON is limited to variable model/renderer settings; identity, ownership, consent, labels, and evaluation results stay relational.
- Customer feedback never changes model weights directly. It is an event with provenance and consent, then becomes a validated training example only through the gated loop below.

## Feature-to-data coverage

| Customer capability | Main tables |
|---|---|
| Accounts, onboarding, privacy, accessibility | `users`, `oauth_accounts`, `user_sessions`, `user_settings`, `data_consents`, `deletion_requests` |
| Teams and collaboration | `workspaces`, `workspace_members`, `roles`, `project_comments`, `approval_requests` |
| Dashboard, folders, tags, projects | `projects`, `project_statuses`, `folders`, `tags`, `project_tags` |
| Upload/import and media library | `media_assets`, `asset_kinds`, `project_assets`, `asset_roles`, `media_streams` |
| Brand kits and caption styles | `brand_kits`, `brand_assets`, `caption_styles`, `render_presets` |
| Transcript, scenes, speakers, audio, beats | `analysis_runs`, `transcripts`, `transcript_segments`, `shot_events`, `audio_events`, `music_analyses`, `beat_events`, `music_sections` |
| Niche and narrative understanding | `niches`, `niche_results`, `narrative_events`, `system_policies`, `policy_versions` |
| Candidate generation and ClipRank | `generation_runs`, `generation_inputs`, `clip_candidates`, `clip_source_segments`, `candidate_scores`, `candidate_hooks` |
| Editor, captions, reframe, B-roll, effects | `edits`, `edit_versions`, `edit_segments`, `caption_tracks`, `caption_cues`, `reframe_tracks`, `reframe_keyframes`, `edit_effects` |
| Music/beat-aware decisions | `beat_sync_plans`, `beat_sync_events`, `effect_types`; speech/story constraints are recorded on the plan |
| Export and rendering | `render_jobs`, `render_outputs`, `render_presets` |
| Publishing and scheduling | `platform_accounts`, `publication_jobs`, `publication_targets` |
| Analytics | `performance_snapshots`, candidate scores, export/publish facts |
| Feedback and personalization | `feedback_events`, feedback subtype tables, `preference_types`, `user_preferences` |
| Safe training loop | `training_consents`, `data_provenance`, `training_examples`, `training_labels`, `datasets`, `dataset_examples`, `training_runs`, `evaluation_runs`, `model_promotions` |

## Core product ER diagram

```mermaid
erDiagram
  USERS ||--o{ WORKSPACE_MEMBERS : joins
  WORKSPACES ||--o{ WORKSPACE_MEMBERS : has
  ROLES ||--o{ WORKSPACE_MEMBERS : grants
  WORKSPACES ||--o{ PROJECTS : owns
  FOLDERS ||--o{ PROJECTS : organizes
  PROJECT_STATUSES ||--o{ PROJECTS : classifies
  PROJECTS ||--o{ PROJECT_ASSETS : uses
  MEDIA_ASSETS ||--o{ PROJECT_ASSETS : attached_as
  ASSET_ROLES ||--o{ PROJECT_ASSETS : role
  ASSET_KINDS ||--o{ MEDIA_ASSETS : kind
  MEDIA_ASSETS ||--o{ MEDIA_STREAMS : contains
  WORKSPACES ||--o{ BRAND_KITS : owns
  BRAND_KITS ||--o{ BRAND_ASSETS : contains
  MEDIA_ASSETS ||--o{ BRAND_ASSETS : supplies
  PROJECTS ||--o{ PROJECT_TAGS : tagged
  TAGS ||--o{ PROJECT_TAGS : labels
  PROJECTS ||--o{ PROJECT_COMMENTS : discusses
  USERS ||--o{ PROJECT_COMMENTS : writes
  PROJECTS ||--o{ APPROVAL_REQUESTS : reviews
```

## Intelligence, generation, and editing ER diagram

```mermaid
erDiagram
  PROJECTS ||--o{ ANALYSIS_RUNS : analyzed_by
  AI_MODEL_VERSIONS ||--o{ ANALYSIS_RUNS : executes
  POLICY_VERSIONS ||--o{ ANALYSIS_RUNS : governs
  ANALYSIS_RUNS ||--o| TRANSCRIPTS : produces
  TRANSCRIPTS ||--o{ TRANSCRIPT_SEGMENTS : contains
  ANALYSIS_RUNS ||--o{ SHOT_EVENTS : detects
  ANALYSIS_RUNS ||--o{ AUDIO_EVENTS : detects
  ANALYSIS_RUNS ||--o{ MUSIC_ANALYSES : produces
  MUSIC_ANALYSES ||--o{ BEAT_EVENTS : contains
  MUSIC_ANALYSES ||--o{ MUSIC_SECTIONS : contains
  ANALYSIS_RUNS ||--o{ NICHE_RESULTS : predicts
  NICHES ||--o{ NICHE_RESULTS : identified_as
  ANALYSIS_RUNS ||--o{ NARRATIVE_EVENTS : finds

  PROJECTS ||--o{ GENERATION_RUNS : generates
  GENERATION_RUNS ||--o{ GENERATION_INPUTS : configured_by
  GENERATION_RUNS ||--o{ CLIP_CANDIDATES : proposes
  CLIP_CANDIDATES ||--o{ CLIP_SOURCE_SEGMENTS : assembled_from
  CLIP_CANDIDATES ||--o{ CANDIDATE_SCORES : receives
  SCORE_TYPES ||--o{ CANDIDATE_SCORES : measures
  CLIP_CANDIDATES ||--o{ CANDIDATE_HOOKS : opens_with
  HOOK_FAMILIES ||--o{ CANDIDATE_HOOKS : reasons_with

  CLIP_CANDIDATES ||--o{ EDITS : becomes
  EDITS ||--o{ EDIT_VERSIONS : versions
  EDIT_VERSIONS ||--o{ EDIT_SEGMENTS : arranges
  EDIT_VERSIONS ||--o{ CAPTION_TRACKS : captions
  CAPTION_TRACKS ||--o{ CAPTION_CUES : contains
  EDIT_VERSIONS ||--o{ REFRAME_TRACKS : reframes
  REFRAME_TRACKS ||--o{ REFRAME_KEYFRAMES : follows
  EDIT_VERSIONS ||--o{ BEAT_SYNC_PLANS : synchronizes
  BEAT_SYNC_PLANS ||--o{ BEAT_SYNC_EVENTS : schedules
  EDIT_VERSIONS ||--o{ EDIT_EFFECTS : applies
  EFFECT_TYPES ||--o{ EDIT_EFFECTS : types
  EDIT_VERSIONS ||--o{ RENDER_JOBS : renders
  RENDER_JOBS ||--o{ RENDER_OUTPUTS : emits
```

## Feedback, personalization, and training ER diagram

```mermaid
erDiagram
  USERS ||--o{ FEEDBACK_EVENTS : creates
  PROJECTS ||--o{ FEEDBACK_EVENTS : contextualizes
  FEEDBACK_TYPES ||--o{ FEEDBACK_EVENTS : types
  FEEDBACK_EVENTS ||--o| CANDIDATE_FEEDBACK : targets
  FEEDBACK_EVENTS ||--o| EDIT_FEEDBACK : targets
  FEEDBACK_EVENTS ||--o| CAPTION_FEEDBACK : targets
  FEEDBACK_EVENTS ||--o| BEAT_SYNC_FEEDBACK : targets
  USERS ||--o{ TRAINING_CONSENTS : authorizes
  FEEDBACK_EVENTS ||--o| DATA_PROVENANCE : traces
  FEEDBACK_EVENTS ||--o{ USER_PREFERENCES : informs
  PREFERENCE_TYPES ||--o{ USER_PREFERENCES : defines
  FEEDBACK_EVENTS ||--o| TRAINING_EXAMPLES : qualifies_as
  TRAINING_EXAMPLES ||--o{ TRAINING_LABELS : labelled
  DATASETS ||--o{ DATASET_EXAMPLES : contains
  TRAINING_EXAMPLES ||--o{ DATASET_EXAMPLES : included
  DATASETS ||--o{ TRAINING_RUNS : trains
  AI_MODEL_VERSIONS ||--o{ TRAINING_RUNS : initializes
  TRAINING_RUNS ||--o{ EVALUATION_RUNS : evaluated_by
  EVALUATION_RUNS ||--o{ MODEL_PROMOTIONS : supports
  AI_MODEL_VERSIONS ||--o{ MODEL_PROMOTIONS : promotes
```

## Safe learning loop

```mermaid
flowchart LR
  A[User actions: choose, reject, trim, correct captions, change hook/effects, export] --> B[Immutable feedback event]
  B --> C{Consent + provenance + retention valid?}
  C -- No --> D[Product analytics only or discard]
  C -- Yes --> E[Validate, redact, deduplicate, abuse checks]
  E --> F[Immediate personal preferences and retrieval]
  E --> G[Versioned training example + labels]
  G --> H[Frozen dataset version and split]
  H --> I[Train challenger model/ranker]
  I --> J[Offline quality, safety, niche and fairness evaluation]
  J --> K{Pass thresholds + human review?}
  K -- No --> L[Reject and retain audit trail]
  K -- Yes --> M[Small canary deployment]
  M --> N{Online quality and safety pass?}
  N -- No --> O[Rollback]
  N -- Yes --> P[Promote version]
  P --> Q[New ranked clips]
  Q --> A
```

Immediate learning means preferences and retrieval/ranking features can update quickly. Shared model training is periodic and versioned. A user can opt out, reset personalization, or request deletion; affected examples and future datasets are then excluded or tombstoned according to policy.

## Beat-aware editing decision order

Every `beat_sync_plan` stores the governing priority: speech intelligibility, narrative continuity, musical structure, then visual novelty. Beat events may trigger cuts, punches, caption emphasis, flashes, or B-roll changes only when minimum shot length, transition density, caption readability, and speech-protection constraints permit them.

## Operational boundaries

- Uploaded media is private by default and is never placed in shared training data without an active `training_consent` covering the purpose and asset class.
- Deleting a project removes or tombstones associated feedback/training lineage according to retention policy and records the request for audit.
- Production jobs should run through a queue worker; request/response PHP processes only create jobs and read status.
- Model and policy output must validate against a named schema version before it can create candidates, edits, or training examples.
