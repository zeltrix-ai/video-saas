# F01 — Project Creation and Video Upload

- **Domain:** project
- **Baseline status (2026-08-23):** partial

## Purpose

Let a user start a project directly or create/select a project while uploading a source video, with secure durable media intake.

## User workflow

Create project or choose upload → enter project/video metadata → upload → validate and probe → video appears in the project with an analysis state.

## Functional rules

- A project may exist without a video and may receive videos later.
- An upload creates one media asset and one project-video association; it must not silently create duplicate projects on retry.
- Reject unsupported, truncated, oversized, or unauthorized media with a recoverable explanation.
- Do not mark analysis ready until storage, checksum, probe, and required stream metadata succeed.

## AI responsibilities

AI is not required to authorize or store uploads. It may suggest a project/video title only as editable metadata.

## Deterministic responsibilities

The server owns authentication, workspace/project IDs, upload limits, MIME/container probing, checksum, storage key, idempotency, and queue creation.

## Dependencies

- F37 exact context
- F58 reliable jobs

## Acceptance cases

1. Creating an empty project and then adding a video succeeds.
2. Uploading a first video can create a new project.
3. Retrying the same completed request does not duplicate the asset or project.
4. A malformed video fails before analysis and shows a safe next action.

## Required tests

T0 upload constraints; T1 filename/size/idempotency helpers; T2 storage/database fakes; T3 valid and damaged synthetic uploads; T5 authorization and concurrency.

## Non-goals

Third-party URL imports and cross-project library search.

