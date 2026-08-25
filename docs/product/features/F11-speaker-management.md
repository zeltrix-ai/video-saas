# F11 — Speaker Management

- **Domain:** understanding
- **Baseline status (2026-08-23):** missing

## Purpose

Identify speakers, let users rename or merge labels, and use corrected identity in transcript, search, framing, and clip instructions.

## User workflow

Diarization proposes Speaker 1/2 → user previews samples → rename, merge, split correction, or mark unknown → dependent views update.

## Functional rules

- Renaming changes metadata, not spoken audio or transcript wording.
- Speaker identity is scoped to the video unless the user explicitly maps it elsewhere within the project.
- Corrections are versioned and invalidate affected derived views predictably.
- Low-confidence or overlapping speech remains marked uncertain.

## AI responsibilities

AI may propose speaker descriptions from grounded context but cannot assert real-world identity without user confirmation.

## Deterministic responsibilities

Diarization, segment-speaker links, rename/merge state, permissions, and downstream invalidation are deterministic.

## Dependencies

- F08
- F37
- F51

## Acceptance cases

1. Renaming Speaker 1 updates all linked segments.
2. Merging speakers does not alter timestamps.
3. Overlapping speech can retain multiple/uncertain attribution.
4. A clip request for a named speaker uses confirmed mappings.

## Required tests

T1 mapping/version tests; T2 diarization fixtures; T3 rename/search/generation; T4 diarization accuracy slices.

## Non-goals

Biometric identity recognition.

