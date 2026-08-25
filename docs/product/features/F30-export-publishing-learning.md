# F30 — Export, Publishing, and Learning

- **Domain:** distribution
- **Baseline status (2026-08-23):** partial

## Purpose

Deliver approved clips in validated formats, optionally publish exact versions, and capture authorized outcomes for improvement.

## User workflow

Choose Ready approved version → select export/publish target → validate
preset/account → render or use existing output → download/schedule → attach
publication and outcome facts → optionally leave categorized product or
exact-version clip feedback and receive a stored receipt.

## Functional rules

- Only the chosen immutable version is exported/published.
- Publishing is never automatic without a connected destination, permissions, and explicit schedule/confirmation.
- Outcome data links to publication and variant identity.
- Feedback may update preferences quickly; shared-model changes remain gated and versioned.
- Feedback entry points support an optional 1-5 rating, versioned category,
  bounded note, and approved attachment according to
  `../FEEDBACK_AND_LEARNING_CONTRACT.md`.
- General product feedback may omit a clip target. Targeted feedback must use
  exact server-validated candidate/artifact/version identity.
- Feedback submission and its preference effect are idempotent; a repeated
  client event cannot create duplicate learning records.

## AI responsibilities

AI may generate editable social copy and summarize outcomes.

## Deterministic responsibilities

File validation, download authorization, destination/schedule validation,
feedback validation and storage, exact-target attribution, idempotent receipts,
publication records, attribution, and learning eligibility are deterministic.

## Dependencies

- F26
- F27
- F33
- F45

## Acceptance cases

1. Exported media matches the approved version and preset.
2. Editing after scheduling does not silently replace the scheduled artifact.
3. Duplicate publish requests do not duplicate posts.
4. Unapproved or QA-failed clips cannot publish.
5. A categorized product review is stored with server-derived identity and an
   idempotent receipt; targeted clip feedback names the exact immutable target.
6. Duplicate feedback events do not duplicate preferences, training examples,
   or notifications.

## Required tests

T1 state/idempotency/attribution/rating validation; T2 export, destination,
feedback persistence, and duplicate-event fixtures; T3 download and
submit-feedback receipt; T5 sandbox publishing, cancellation, security, and
feedback abuse/load.

## Non-goals

Guaranteed engagement.
