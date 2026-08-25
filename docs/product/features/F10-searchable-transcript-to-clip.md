# F10 — Searchable Transcript to Clip

- **Domain:** understanding
- **Baseline status (2026-08-23):** missing

## Purpose

Let users find words or phrases, jump to their timestamps, highlight transcript text, and turn the selection into a clip.

## User workflow

Search transcript → matching sentences highlighted → click result to seek → select contiguous words → “Make clip from selection” → preview/adjust boundaries → create.

## Functional rules

- The selection affordance appears on mouse, keyboard, and touch selection.
- Search supports exact and normalized text without changing source words.
- Selected word IDs map to immutable transcript timestamps.
- Suggested boundary expansion is previewed and reversible.

## AI responsibilities

AI may recommend safer context and a title/hook, grounded in the selection and nearby transcript.

## Deterministic responsibilities

Search, word selection, timestamp mapping, source bounds, cue identity, and candidate creation are deterministic.

## Dependencies

- F08
- F11
- F37
- F45

## Acceptance cases

1. Selecting a sentence creates the matching source interval.
2. The UI clearly teaches the highlight-to-clip action on first use.
3. A selection crossing unavailable transcript data is blocked with explanation.
4. Transcript corrections preserve or intentionally remap selection lineage.

## Required tests

T1 token/timestamp mapping; T2 transcript API; T3 mouse/keyboard/touch selection; accessibility checks.

## Non-goals

Editing the spoken source merely by changing transcript text.
