# F51 — Multi-Speaker and Screenshare Intelligence

- **Domain:** understanding
- **Baseline status (2026-08-23):** partial

## Purpose

Understand who is speaking, reactions, overlap, and screenshare/presentation changes so selection and portrayal follow the real focus.

## User workflow

Analyze tracks/frames/audio → diarize and detect faces/screenshares → align active speaker and visual regions → expose evidence in Video Map → use in layout/reframe.

## Functional rules

- Audio speaker and visible face are separate signals and may disagree.
- Overlapping speech, off-camera speakers, reactions, and shared media retain uncertainty/multiple roles.
- Screenshare regions and changes are timestamped.
- User corrections in Speaker Management override presentation labels.

## AI responsibilities

AI reasons about conversational importance, reaction value, and which visual region supports the spoken content.

## Deterministic responsibilities

Diarization, face tracks, lip/activity evidence where used, screenshare detection, alignment, confidence, timestamps, and correction application are controlled.

## Dependencies

- F08
- F38
- F40

## Acceptance cases

1. Rapid speaker switching updates focus without unstable jumping beyond policy.
2. A screenshare explanation preserves readable shared content.
3. Off-camera speech does not force a nonexistent face crop.
4. Overlap is represented rather than assigned falsely to one speaker.

## Required tests

T1 alignment/confidence/state; T2 multi-track fixtures; T3 speaker/screenshare renders; T4 diarization/focus human review.

## Non-goals

Real-world biometric identification.
