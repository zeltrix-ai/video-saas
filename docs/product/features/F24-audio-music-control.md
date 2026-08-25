# F24 — Audio and Music Control

- **Domain:** editing
- **Baseline status (2026-08-23):** partial

## Purpose

Give users safe control over speech, source audio, music, fades, ducking, beat accents, and cleanup.

## User workflow

Open audio panel → choose authorized track or no music → set mix/intensity/section → preview waveform and protected speech → apply and QA.

## Functional rules

- Speech intelligibility outranks musical structure and visual novelty.
- Music is opt-in from an authorized available asset; absence is valid.
- Ducking, fades, gain, beat events, and accent density have validated ranges.
- Audio edits are versioned and can be locked independently.

## AI responsibilities

AI recommends mood, section, intensity, and accent moments from narrative and audio evidence.

## Deterministic responsibilities

Decode, loudness/peak measurement, beat detection, gain envelopes, ducking, mixing, clipping prevention, versioning, and rendering are deterministic.

## Dependencies

- F08
- F18
- F39
- F45

## Acceptance cases

1. Dialogue remains intelligible under the selected music.
2. No final output exceeds the defined audio peak gate.
3. Changing layout does not alter locked audio.
4. Missing/corrupt music fails safely or renders without music according to user choice.

## Required tests

T1 gain/beat/accent rules; T2 audio fixtures; T3 rendered mix; T4 intelligibility and taste review.

## Non-goals

Unlicensed external music acquisition.
