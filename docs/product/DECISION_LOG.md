# Product decision log

Decisions are append-only. A superseding decision names the earlier ID rather than rewriting history.

## D001 — Competitive category

- **Decision:** takeclipps competes with specialized AI clipping platforms, not full professional video editors.
- **Consequence:** prioritize clipping intelligence, campaign control, reliability, and review rather than full non-linear editing.

## D002 — Project and video relationship

- **Decision:** one project may contain several videos; users select and operate on one video at a time unless starting an explicit batch.
- **Consequence:** every relevant job carries an exact server-validated `video_id`; users do not type video numbers in prompts.

## D003 — Clip quantity

- **Decision:** per-video default is Up to 3, MVP maximum is 5, and AI may return fewer.
- **Consequence:** requested count is a ceiling, not a quota. “Find more” reuses cached analysis.

## D004 — Campaign guidelines

- **Decision:** users can provide campaign guideline files before generation; AI proposes rule extraction; users confirm the enforceable version.
- **Consequence:** unconfirmed extraction cannot silently govern output. Rule evidence and conflicts remain inspectable.

## D005 — Video-first understanding

- **Decision:** show a Video Map, summary, timestamps, transcript, and speakers before asking users what clips they want.
- **Consequence:** discovery and editing use the same versioned analysis foundation.

## D006 — Transcript selection

- **Decision:** selecting transcript text exposes a clear “Make clip from selection” action.
- **Consequence:** the UI must teach discoverability; selection maps to bounded source timestamps and editable safe boundaries.

## D007 — Persistent contextual chat

- **Decision:** chat is a persistent bottom composer inside the selected video/clip workspace, not a floating support popup.
- **Consequence:** chat is available before and after generation and receives exact current context automatically.

## D008 — Manual and chat parity

- **Decision:** users can perform creative changes through chat or manual controls; AI-only hidden layouts, templates, or filters are prohibited.
- **Consequence:** both surfaces write the same versioned edit model and use the same approved creative library.

## D009 — Intent, negatives, and locks

- **Decision:** the agent interprets implied requests, converts explicit negative instructions into locks, clarifies material ambiguity, and shows a plan when required.
- **Consequence:** locked properties cannot be silently modified by regeneration or repair.

## D010 — Layout diversity

- **Decision:** batches should not repeat one generic centered/blurred layout by default.
- **Consequence:** portrayal is content-aware and diversity-aware while preserving brand consistency; users can choose Consistent, Balanced, Maximum diversity, or Manual.

## D011 — Test before delivery

- **Decision:** every final clip receives a private test render and required ClipGuard checks before being presented as Ready.
- **Consequence:** repair and retest are bounded; unresolved clips are withheld or routed to review.

## D012 — Reliable AI boundary

- **Decision:** Qwen interprets and proposes versioned structured plans; deterministic services execute validated actions.
- **Consequence:** model-generated commands, paths, SQL, URLs, or FFmpeg graphs are never executed directly.

## D013 — Valid abstention

- **Decision:** “No qualifying clip found” and fewer-than-requested results are valid outcomes.
- **Consequence:** weak fallback clips cannot be added solely to satisfy count.

## D014 — Retained reliability foundation

- **Decision:** F36-F49 are product requirements, including edit plans, exact context, evaluation, release gates, advanced ClipGuard, bounded repair, history, receipts, monitoring, rollback, and staged release.
- **Consequence:** feature completion includes operational proof, not only visible UI.

## D015 — Additional retained competitive features

- **Decision:** retain multilingual clipping, multi-speaker/screenshare intelligence, coverage/deduplication, existing-text detection, team review, social calendar, performance learning, A/B variants, reliable jobs, and mobile review.

## D016 — Explicitly removed additions

- **Decision:** remove cross-project content search, advanced import sources, rights/safety asset provenance, public API/webhooks, and dedicated privacy/retention controls from the feature list.
- **Consequence:** these receive no F-number. Baseline security, authorization, consent, and legal duties still apply.

## D017 — Immutable exact-video execution context

- **Decision:** `project_videos.video_id` is the server-owned identity for every video-scoped request and job. Project-only compatibility is permitted only when the authorized project has exactly one active video; multi-video requests must name an authorized exact video.
- **Consequence:** display names and sort order may change without changing identity. Generation request IDs are idempotent within a workspace, per-video clip count defaults to 3 and caps at 5, and workers must resolve media through the validated project/video relationship rather than a first-source fallback. This decision completes only the F58 support needed by the first slice; it does not declare the wider reliability feature complete.

## D018 — Versioned project defaults and explicit batch children

- **Decision:** project defaults are typed, revisioned server state. A video stores only explicit override keys; every generation stores the resolved values and their project/video/request source. Batch submission accepts an explicit set of active `video_id` values and creates a separately traceable generation run, job, and settings snapshot for each child.
- **Consequence:** changing a default cannot rewrite past generations or an explicit video override. Reset deletes the override so the video immediately inherits the current default. Project creation, upload, reorder, default updates, and batch submission use server-enforced idempotency or optimistic revisions where required; model output never supplies IDs, paths, SQL, or execution arguments. This does not complete F58's leases, cancellation, recovery, retry/backoff, or dead-letter contract.

## D019 — Immutable untrusted guideline sources

- **Decision:** F04 stores uploaded and pasted campaign documents as immutable, checksummed source versions processed only by deterministic parsers. Selecting a current document source is not AI rule extraction, confirmation, or enforcement.
- **Consequence:** PDF, DOCX, TXT, Markdown, and pasted text remain inspectable untrusted data; failed or incomplete versions cannot become current. Exact server-owned project/version context, request idempotency, and bounded document-job lease recovery are required. F05 and F06 must create separate proposed-rule and confirmed-rule states, and this decision does not complete all of F37 or F58.

## D020 — F40 evaluation-foundation bootstrap dependency

- **Decision:** Remove F48 as an implementation prerequisite of F40 while retaining all of F40's own frozen-version, lineage, evidence, reproducibility, and rollback-target requirements.
- **Consequence:** This changes only the F40-to-F48 dependency edge. It does not weaken, remove, or redefine the functional or acceptance contracts of F40, F48, or any other feature. The executable foundation order is F40 → F41 → F58 → F37 → F45 → F48 → F36/F38 → F05.

## D021 — Core context dependency satisfaction with deferred publication extension

- **Decision:** The verified core context capability of F37 may satisfy the F37 dependency of non-publication features. Core context is server-owned, authorized, and immutable for every applicable workspace and account, project, video, clip, guideline and guideline version, chat scope, job and generation request, edit or artifact version, and relevant settings and policy version. Publication-specific context remains a deferred extension of F37 and must be completed together with F55. That extension includes the connected publishing platform, authorized destination account, frozen approved Ready artifact and exact clip version, post or schedule identity, calendar time and timezone, publication request and idempotency identity, and cancellation or reschedule context.
- **Consequence:** D021 resolves the dependency-cycle consequence encountered after D020. F37 remains Partial until the publication extension passes with F55. F45, F36, F38, F54, and other non-publication features may use verified F37 core evidence when it covers their complete behavior and must not require publication context unless they schedule, publish, cancel, or reschedule. F55 depends on verified F37 core and owns implementation and verification of the remaining publication extension. Completing a dependent feature cannot prematurely mark F37 Implemented. This refines dependency satisfaction only; it does not weaken authorization, exact identity, stale-context protection, versioning, audit, or any F37 acceptance requirement. The immediate executable foundation order is verified F37 core + F41 + F58 → F45 → F48 → F36/F38 → F05.

## D022 — Campaign Rule Scope Precedence

- **Decision:** Campaign-rule scope specificity increases in this order: `project < platform < video < clip`. A matching more-specific rule takes precedence over a less-specific rule only when both rules apply to the same exact target context and overlap in their governed subject, predicate, or constraint. A platform-specific rule may override an overlapping project default only for that platform; a video-specific rule may override an overlapping project or platform rule only for that video; and a clip-specific rule may override an overlapping project, platform, or video rule only for that clip. A more-specific rule never overrides an unrelated rule, and non-overlapping rules do not conflict. Contradictory rules at equal specificity remain blocking until an authorized user resolves them in a new immutable confirmed version. Newest-rule-wins, last-write-wins, category ordering, model preference, confidence score, and hidden precedence are prohibited as equal-scope conflict resolvers. AI may explain conflicts and propose choices, but it cannot choose precedence, resolve material campaign intent, activate a version, or act on the user's behalf.
- **Consequence:** A platform-specific exception predictably overrides an overlapping project default for that platform. Historical rule versions and existing governed work remain unchanged. Every material user resolution creates a new immutable version and remains visible in audit history. This decision defines the versioned deterministic policy required by F07 without changing any feature ID, feature meaning, exclusion, or unrelated acceptance contract.

## D023 — User feedback and gated learning

- **Decision:** users may submit categorized product feedback, optional 1-5 ratings and notes, exact-version clip feedback, and team/client review feedback. The application stores server-attributed, idempotent records and may use them for transparent user/workspace personalization. Shared-system or model improvement requires explicit applicable consent, provenance, minimization/redaction, human curation, frozen evaluation, F40/F41 promotion gates, and an F48 rollback target. Raw reviews, comments, engagement, or customer media never trigger automatic online training.
- **Consequence:** F30 owns collection and attribution, F54 owns exact-version collaborative review, and F56 owns consented curation and the controlled learning loop under `FEEDBACK_AND_LEARNING_CONTRACT.md`. Missing, denied, or withdrawn consent prevents new shared-training inclusion. This adds no feature ID and does not change the retained 59-feature count.
