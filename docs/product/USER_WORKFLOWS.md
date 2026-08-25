# Canonical user workflows

These workflows define how features combine. Individual feature specifications may add detail but must not contradict these sequences without a recorded decision.

## 1. Project and source-video workflow

Create project or upload first video
→ project exists
→ add one or more videos
→ Project Manager lists each video separately
→ select one video
→ all analysis, chat, generation, editing, QA, and review actions inherit its internal `video_id`.

The user is never required to type “video 1” or “video 2.” The selected-video header, thumbnail, filename, duration, and processing state make scope visible.

Project defaults flow down to videos. A video override affects only that video and can be reset to inherit the project value.

## 2. Campaign guideline workflow

Open project campaign settings
→ upload or paste a supported guideline
→ AI extracts proposed rules with source references
→ user reviews Mandatory, Preferred, Avoid, and Prohibited groups
→ conflicts and uncertainty are shown
→ user confirms a guideline version
→ that version becomes active for new generation and editing work.

AI-extracted text is never enforceable until confirmed. Existing edits keep the guideline version that governed them unless the user explicitly revalidates against a newer version.

Current implementation boundary: F05 creates immutable versioned **Proposed
rules** only. F06 lets an authorized user accept, edit, or reject each proposal,
explicitly resolve or accept material uncertainty, and confirm a new immutable
version. One optimistic active pointer governs future work. Generation freezes
that exact active version; later confirmations do not retarget existing jobs.
No AI response can confirm or activate a rule.

## 3. Video understanding workflow

Video selected
→ media probe and safety validation
→ transcription and word timing
→ speaker, scene, audio, visual, screenshare, and source-text analysis
→ grounded Video Map
→ user sees a summary, chapters/events, speakers, and timestamps
→ transcript is searchable and synchronized to playback.

The Video Map is cached and versioned. “Find more” reuses it unless the source or an analysis-critical setting changed.

## 4. Directed clip generation workflow

Select clip count for the current video
→ default Up to 3; allowed MVP maximum 5
→ optionally choose AI decides
→ enter Must, Prefer, Avoid, and Never instructions
→ system forms a larger internal candidate pool
→ candidates are grounded, deduplicated, scored, and compliance-checked
→ only candidates passing the quality gate are returned.

The result may contain fewer clips than requested. Each returned candidate shows source range, evidence, selection reason, score dimensions, guideline result, and a “Find more” action.

## 5. Transcript selection workflow

Search or browse transcript
→ select contiguous text
→ contextual action appears: “Make clip from selection”
→ system previews source boundaries and suggests safe word/sentence edges
→ user accepts or adjusts
→ a grounded candidate is created without reprocessing the source.

Speaker labels are editable. Renaming a speaker updates presentation metadata, not the transcript’s spoken words.

## 6. Opening Lab workflow

Open a candidate
→ inspect the current spoken opening
→ request grounded hook alternatives
→ compare spoken-source, truthful text-overlay, and no-added-hook options
→ preview each variant
→ select one or retain the original.

Generated hooks may reframe verified meaning but cannot invent outcomes, people, amounts, promises, or quotations.

## 7. Manual and conversational editing workflow

Open the selected video or clip workspace
→ persistent composer is available at the bottom of the page
→ user can type, attach an image where supported, or use manual controls
→ chat automatically receives current project/video/clip context
→ AI interprets intent and displays a structured change plan when confirmation is required
→ user applies, revises, or cancels
→ deterministic tools create a new edit version
→ preview renders and ClipGuard runs
→ chat returns a change receipt and QA state.

“Do it for me” applies an approved plan. “Show me how” guides the equivalent manual controls. Manual and chat changes operate on the same underlying state.

Negative instructions such as “do not change the captions” become hard locks for that request. Ambiguous or conflicting requests trigger the smallest necessary clarification.

The structured plan preview lists affected intervals/properties, preserved
properties and locks, assumptions, and whether confirmation is required. A
confirmed plan is applied once under its idempotency identity and becomes an
immutable edit version; an invalid, stale, unauthorized, or incompatible plan
changes nothing.

## 7a. Campaign conflict and version workflow

Authorized user confirms a reviewed proposal set
→ deterministic D022 scan groups duplicates, material contradictions,
constraint incompatibilities, matching scope overrides, and version changes
→ advisory conflicts remain visible and inspectably policy-resolved where
applicable
→ unresolved equal-scope material conflicts block activation
→ user chooses precedence, rejects a rule, or edits a rule and records a reason
→ a new immutable confirmed child version and resolution audit are created
→ the child becomes active only if its follow-up scan has no blocking conflict.

Existing candidates, generations, clips, edits, and jobs keep their original
governing rule version. Revalidation is a separate explicit action against a
user-selected rule version and appends a compliance result; it never rewrites
the original result or silently retargets existing work. AI may explain the
conflict but cannot choose the material resolution or activate a version.

## 8. Creative portrayal workflow

For every clip, the user can inspect and change layout, template, filter, caption style, visual focus, B-roll, pacing, music, brand, CTA, and platform version where supported.

AI chooses only from the same approved, versioned creative library exposed to the user. In a batch, the diversity planner avoids repeating a generic portrayal unless the user selects Consistent mode or the content only supports one safe layout.

## 9. ClipGuard workflow

Edit version rendered privately
→ technical checks run
→ semantic and campaign checks run
→ pass: output becomes Ready
→ repairable failure: typed repair plan changes only affected properties
→ render and test again, within the attempt limit
→ unresolved failure: output becomes Needs review or Failed and is withheld.

The user may view a concise QA summary. Internal diagnostic detail remains available to authorized reviewers.

## 10. Review, approval, and distribution workflow

Ready clip
→ compare versions or A/B variants
→ comment, request changes, approve, or reject
→ approved version can be exported or scheduled
→ publishing requires an explicitly connected destination and confirmation
→ authorized performance outcomes attach to the exact published variant
→ outcomes inform reporting and gated learning, never silent online weight updates.

Under D021, non-publication work uses the verified immutable F37 core context.
The F55 publishing workflow must extend it with the exact connected platform,
authorized destination, frozen approved artifact/version, schedule identity,
time/timezone, publication idempotency identity, and cancel/reschedule context.

## 11. Product feedback and controlled improvement workflow

User selects **Give feedback** from the application, candidate results, clip
review, or export surface
→ optionally rates the experience and selects a category
→ adds a bounded note and optional approved image
→ the server stores an idempotent record with exact user and applicable
project/candidate/version context
→ scoped preference updates may improve that user's or authorized workspace's
experience
→ explicit training consent is checked separately
→ eligible feedback enters a pending, provenance-linked curation pool
→ redaction, deduplication, abuse checks, and human validation run
→ a frozen challenger is evaluated against the current champion
→ only an authorized passing release is promoted with a rollback target.

General product feedback does not require a clip target. Clip and review
feedback always retain exact immutable target identity. Raw feedback never
changes production model weights, prompts, ranking policy, or releases
directly. The complete contract is in
[FEEDBACK_AND_LEARNING_CONTRACT.md](FEEDBACK_AND_LEARNING_CONTRACT.md).

## 12. Recovery workflow

Job interrupted or failed
→ state and last completed stage remain visible
→ safe idempotent retry resumes or restarts from the correct checkpoint
→ duplicate requests do not create duplicate chargeable work or publications
→ user can cancel when the current stage permits
→ failure message explains what happened and the available next action.

## 13. Monitoring and rollback workflow

Authorized owner or administrator opens Monitoring & rollback
→ inspect the current release pointer, complete version manifest, safe metrics,
alerts, and immutable control audit
→ trace a failure to an exact frozen release snapshot
→ pause new work when required
→ select the approved bundle's explicit rollback target
→ execute an idempotent, optimistic-lock-protected rollback
→ verify that new work uses the restored path while existing jobs, edit
versions, renders, and historical artifacts retain their original lineage.

A viewer or editor cannot access release controls or sensitive telemetry. One
invalid or unusually difficult input remains an isolated alert unless the
predeclared distinct-input and failure-rate thresholds prove a systemic issue.
