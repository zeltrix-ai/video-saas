# F34 — Adaptive Portrayal and Layout Diversity

- **Domain:** editing
- **Baseline status (2026-08-23):** missing

## Purpose

Choose content-appropriate visual treatments and prevent every generated clip from using the same generic centered/blurred presentation.

## User workflow

Generate batch → analyze content needs → choose Consistent, Balanced default, Maximum diversity, or Manual → assign compatible portrayals → preview/override.

## Functional rules

- Diversity is constrained by content, brand, platform, accessibility, and available layouts.
- Batch diversity considers layout family, focus behavior, text treatment, B-roll, transitions, and pacing without random decoration.
- Same layout may repeat when it is the only safe fit or Consistent mode is selected.
- Every automatic choice is manually replaceable.

## AI responsibilities

AI classifies content moments and proposes compatible portrayal families and diversity goals.

## Deterministic responsibilities

Library compatibility, diversity distance, brand constraints, deterministic assignment/tie-breaks, versioning, and rendering are controlled.

## Dependencies

- F08
- F21
- F35
- F39
- F41
- F52

## Acceptance cases

1. Three suitable clips in Balanced mode do not all receive the same generic treatment.
2. Screenshare content receives a screenshare-compatible layout.
3. Brand constraints remain consistent across diverse layouts.
4. Manual mode makes no unrequested layout substitutions.

## Required tests

T1 compatibility/diversity scoring; T2 planner fixtures; T3 batch renders; T4 taste, readability, and consistency review.

## Non-goals

Random effects solely to appear different.

