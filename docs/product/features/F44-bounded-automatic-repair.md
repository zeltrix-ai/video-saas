# F44 — Bounded Automatic Repair

- **Domain:** qa
- **Baseline status (2026-08-23):** missing

## Purpose

Repair known, safely correctable ClipGuard failures without unlimited regeneration or unrelated changes.

## User workflow

Typed repairable failure → select allowlisted strategy → validate against locks/rules → create new edit version → render/retest → stop on pass, attempt limit, non-repairable, or repeated signature.

## Functional rules

- Default maximum is three attempts unless a versioned policy sets a lower value.
- Each strategy names allowed changed properties and expected postconditions.
- Repeated identical failure stops early.
- Critical semantic uncertainty, lock conflict, or no safe strategy routes to review.
- Original and every repair version remain recoverable.

## AI responsibilities

AI may choose among allowed semantic repair strategies and explain tradeoffs.

## Deterministic responsibilities

Attempt counter, strategy allowlist, lock/policy validation, version creation, render orchestration, repeated-signature detection, and terminal state are deterministic.

## Dependencies

- F18
- F33
- F43
- F45
- F46
- F47
- F58

## Acceptance cases

1. Caption collision is repaired by an allowed placement/size strategy without changing locked wording.
2. Third failed attempt stops and routes to review.
3. Non-repairable grounding failure never triggers cosmetic rerenders.
4. Receipt lists each attempted repair and result.

## Required tests

T1 attempt/state/strategy/postcondition; T2 injected failures; T3 fail-repair-pass and fail-limit flows; T5 chaos/timeouts.

## Non-goals

Open-ended model/render loops.

