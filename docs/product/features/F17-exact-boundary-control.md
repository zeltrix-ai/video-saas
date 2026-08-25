# F17 — Exact Boundary Control

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Let users inspect and adjust the precise source start/end of a candidate while protecting words, context, and media bounds.

## User workflow

Open candidate → drag timeline handles or select transcript boundaries → preview → optional safe-boundary suggestion → save new edit version.

## Functional rules

- Controls support frame/time entry and transcript word boundaries as available.
- Never exceed source duration or create non-positive intervals.
- Warn when a cut begins/ends mid-word, removes required context, or breaks a confirmed rule.
- Boundary changes update captions, duration, and dependent QA.

## AI responsibilities

AI may suggest nearby speech, silence, or shot boundaries and explain context tradeoffs.

## Deterministic responsibilities

Timestamp math, snapping, bounds, versioning, caption clipping, and render interval are deterministic.

## Dependencies

- F08
- F10
- F37
- F45

## Acceptance cases

1. Start/end edits match preview and export.
2. Unsafe mid-word cut receives a nearby suggestion without forced change.
3. Undo restores the prior interval.
4. Two clips from the same source keep independent boundaries.

## Required tests

T1 timestamp/snap/cue clipping; T2 API concurrency; T3 timeline/transcript/export alignment.

## Non-goals

Unbounded freeform timeline editing.

