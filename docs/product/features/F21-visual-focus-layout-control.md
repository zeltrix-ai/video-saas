# F21 — Visual Focus and Layout Control

- **Domain:** editing
- **Baseline status (2026-08-23):** partial

## Purpose

Keep the correct speaker, object, or screenshare visible and let users override framing and layout by segment.

## User workflow

Open visual panel → inspect automatic focus track → choose layout or focus target globally/by segment → adjust crop/keyframes → preview and save.

## Functional rules

- Layout and reframe are separate: layout arranges regions; reframe controls content inside a region.
- Automatic focus may follow active speaker, confirmed object, screenshare, or manual target.
- Manual keyframes take precedence over automatic tracking in their scope.
- Changes must respect aspect ratio, safe zones, minimum subject visibility, and stability limits.

## AI responsibilities

AI recommends content-appropriate layouts and target changes using Video Map evidence.

## Deterministic responsibilities

Tracking, crop math, keyframe interpolation, compatibility validation, safe-zone constraints, versioning, and rendering are deterministic.

## Dependencies

- F08
- F39
- F45
- F51

## Acceptance cases

1. A two-speaker segment follows the confirmed active speaker.
2. A screenshare segment switches to a compatible layout.
3. Manual crop override survives regeneration when locked.
4. No crop exceeds source bounds or produces invalid dimensions.

## Required tests

T1 crop/keyframe/precedence; T2 tracking fixtures; T3 rendered speaker/screenshare scenarios; T4 stability and subject-coverage review.

## Non-goals

Professional freeform compositing.

