# F20 — Caption Editor

- **Domain:** editing
- **Baseline status (2026-08-23):** partial

## Purpose

Provide accurate, readable, synchronized captions with full manual correction and style control.

## User workflow

Open caption panel → inspect cue/word timing and speaker → edit text/timing/style/placement → preview → save version → ClipGuard.

## Functional rules

- Source transcript, caption copy, and user overrides remain distinct.
- Edits never change the source transcript unless the user chooses transcript correction separately.
- Styles come from the versioned creative library and respect safe zones.
- Existing source text detection informs placement and duplicate-caption avoidance.

## AI responsibilities

AI may suggest punctuation, emphasis, line breaks, placement, and styles while preserving spoken meaning.

## Deterministic responsibilities

Cue construction, word timing, overrides, style IDs, fonts, safe zones, render escaping, and versioning are deterministic.

## Dependencies

- F17
- F39
- F45
- F53

## Acceptance cases

1. Correcting one cue persists through render and reload.
2. Placement avoids detected source text or explains conflict.
3. Captions stay inside the clip interval and safe zone.
4. Undo restores prior cue text/timing/style.

## Required tests

T1 cue/timestamp/escaping/layout; T2 persistence/font fixtures; T3 rendered alignment and mobile editor; T4 readability human review.

## Non-goals

Changing what the speaker actually said.

