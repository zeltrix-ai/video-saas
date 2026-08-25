# F53 — Existing Caption and Text Detection

- **Domain:** understanding
- **Baseline status (2026-08-23):** partial

## Purpose

Detect burned-in captions, logos, lower thirds, watermarks, and other source text so new overlays do not collide or duplicate them.

## User workflow

Analyze representative frames/regions over time → classify text regions → show source-text map → auto-place/avoid, choose clean layout, or use supported removal option.

## Functional rules

- Presence, region, interval, confidence, and likely type are stored.
- Low-confidence detection cannot justify destructive removal.
- Generated captions avoid detected regions and duplicate-caption policy.
- Removal, when supported, is explicit, previewed, bounded, and QA-checked.

## AI responsibilities

Vision/OCR models classify text purpose and whether generated overlays would conflict.

## Deterministic responsibilities

Frame sampling, OCR boxes, tracking, temporal aggregation, safe-zone geometry, policy, placement, and render masks are deterministic.

## Dependencies

- F08
- F38
- F40

## Acceptance cases

1. Known burned-in captions trigger avoidance/no-duplicate behavior.
2. A transient lower third only constrains its active interval.
3. False uncertain detection can be manually corrected.
4. Unsupported removal offers placement/clean alternatives.

## Required tests

T1 geometry/temporal aggregation; T2 text fixtures; T3 caption placement/removal where supported; T4 false-positive/negative review.

## Non-goals

Guaranteed perfect object/text removal from every source.
