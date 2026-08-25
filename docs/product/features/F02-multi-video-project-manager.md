# F02 — Multi-Video Project Manager

- **Domain:** project
- **Baseline status (2026-08-23):** partial

## Purpose

Allow several source videos inside one project while making the active video and its independent work unmistakable.

## User workflow

Open project → see video list/cards → add, rename, reorder, archive, or select a video → selected-video workspace opens.

## Functional rules

- Selection is represented by immutable `video_id`, not display order or filename.
- Generation, transcript, chat, edit, QA, and review queries filter by the selected video.
- Project deletion and video removal are distinct operations with confirmation.
- Batch actions create separately traceable per-video jobs.

## AI responsibilities

AI may summarize video states but cannot infer the active video from chat wording when the server context is absent.

## Deterministic responsibilities

The UI and APIs carry `video_id`; the worker loads that exact asset after ownership validation. No first-source `LIMIT 1` fallback is allowed.

## Dependencies

- F01
- F37
- F58

## Acceptance cases

1. A project contains three videos and each opens independently.
2. Generating on video B never reads transcript, frames, candidates, or settings from A/C.
3. Renaming/reordering does not change identity.
4. Removing one video does not delete other project videos.

## Required tests

T1 scoping/state tests; T2 database authorization; T3 three-video isolation; T5 concurrent jobs and deletion races.

## Non-goals

Searching across unrelated projects.

