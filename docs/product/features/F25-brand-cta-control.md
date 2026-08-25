# F25 — Brand and CTA Control

- **Domain:** editing
- **Baseline status (2026-08-23):** partial

## Purpose

Apply consistent approved brand elements and truthful calls to action at project or video scope.

## User workflow

Choose/create brand settings → preview logo, colors, fonts, watermark, intro/outro, and CTA → inherit or override → apply to selected clips.

## Functional rules

- Brand elements reference versioned creative-library assets and allowed placements.
- CTA content must comply with confirmed campaign rules and source truth.
- Brand safe zones, contrast, duration, and collision constraints are enforced.
- A project default never overwrites an explicit video/clip override.

## AI responsibilities

AI may recommend a CTA type, timing, and wording grounded in campaign goals and evidence.

## Deterministic responsibilities

Asset authorization, style tokens, inheritance, placement, text validation, rendering, and version snapshots are deterministic.

## Dependencies

- F03
- F06
- F39
- F45

## Acceptance cases

1. Brand defaults apply consistently to inheriting clips.
2. One clip override remains independent.
3. A prohibited CTA claim is blocked.
4. Logo/caption/CTA collisions fail QA or trigger a safe repair.

## Required tests

T1 inheritance/contrast/placement; T2 asset permissions; T3 brand render; T4 readability and compliance review.

## Non-goals

Inventing performance claims or brand assets.
