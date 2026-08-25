# F22 — Pacing Cleanup

- **Domain:** editing
- **Baseline status (2026-08-23):** partial

## Purpose

Remove or shorten pauses, fillers, repetitions, and dead space without damaging meaning, speech, or natural rhythm.

## User workflow

Choose pacing intensity or inspect suggestions → preview removals/shortenings → protect regions → apply → render and compare.

## Functional rules

- Each proposed removal has source evidence and a reversible edit segment.
- Never remove words merely because ASR confidence is low.
- Protect punchlines, reactions, music beats, intentional silence, screenshares, and campaign-required context.
- Intensity controls thresholds, not arbitrary model freedom.

## AI responsibilities

AI classifies narrative purpose and proposes which pauses/repetitions are safe or valuable.

## Deterministic responsibilities

Silence/filler detection, interval surgery, minimum gaps, crossfades, A/V continuity, locks, versioning, and render plans are deterministic.

## Dependencies

- F08
- F17
- F18
- F45

## Acceptance cases

1. A filler removal does not clip neighboring phonemes.
2. Intentional dramatic silence can be retained.
3. Applying Strong versus Light produces explainable threshold changes.
4. Undo restores exact prior timing.

## Required tests

T1 interval/crossfade math; T2 speech/silence fixtures; T3 A/V render; T4 naturalness and meaning review.

## Non-goals

Automatically rewriting speech content.

