# F19 — Opening Lab for Grounded Hooks

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Generate and compare truthful opening treatments without detaching the clip from source meaning.

## User workflow

Open Opening Lab → view original spoken opening → generate a small set of grounded alternatives → preview → choose, edit, or retain original.

## Functional rules

- Variants distinguish spoken-source hooks from added text overlays.
- Every generated claim links to source evidence and identifies transformation type.
- No invented quote, result, amount, person, urgency, or causal promise.
- Hook changes cannot conceal necessary qualifying context.

## AI responsibilities

Qwen proposes niche-appropriate hook variants and explanations from verified evidence.

## Deterministic responsibilities

Evidence validation, prohibited-claim checks, variant versioning, preview rendering, selection, and rollback are deterministic.

## Dependencies

- F09
- F14
- F17
- F36

## Acceptance cases

1. Each generated hook is supportable by the source.
2. A misleading high-curiosity variant is rejected.
3. User can compare at least original and generated alternatives.
4. Selecting a hook creates a new reversible version.

## Required tests

T1 claim/evidence validators; T2 hook fixtures; T3 preview/select/undo; T4 truthfulness and preference review.

## Non-goals

Inventing a new spoken sentence or cloning the speaker by default.
