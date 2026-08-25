# F43 — Advanced Technical and Semantic ClipGuard

- **Domain:** qa
- **Baseline status (2026-08-23):** partial

## Purpose

Implement the actual technical, visual, audio, semantic, and campaign checks orchestrated by F33.

## User workflow

Rendered output plus lineage → determine required check suite → run deterministic probes and AI-assisted checks → store typed findings/evidence → aggregate.

## Functional rules

- Technical checks include full decode, duration, resolution, frame rate, black/frozen/missing frames, A/V sync, audio presence/peaks, font/render errors, safe zones, collisions, and duplicate captions.
- Semantic checks include caption-speech agreement, active-speaker/framing, hook truthfulness, standalone context, layout fit, visual legibility, and campaign meaning.
- Checkers use known-good/bad fixtures and calibrated confidence.
- Uncertain critical findings never auto-pass.

## AI responsibilities

Vision-language and language evaluators assess semantic/subjective properties using frames, audio/transcript evidence, rules, and explicit rubrics.

## Deterministic responsibilities

Media probes, signal measurements, OCR geometry, cue comparison, required-check selection, evidence capture, thresholds, and result storage are deterministic.

## Dependencies

- F09
- F20
- F21
- F27
- F33
- F40
- F41
- F53

## Acceptance cases

1. Known frozen/black/collision/audio-clipping fixtures fail the right check.
2. Misaligned captions or wrong-speaker framing is detected or routed to review.
3. Clean golden renders pass without excessive false failures.
4. Every finding links to output time/region or rule evidence.

## Required tests

T1 signal/geometry/check aggregation; T2 known-good/bad corpus; T3 full rendered suite; T4 false-positive/negative human adjudication.

## Non-goals

Replacing human review for new subjective failure classes.

