# F46 — Change Receipts

- **Domain:** chat
- **Baseline status (2026-08-23):** missing

## Purpose

Tell users exactly what changed, what remained locked, what was tested, and what requires attention after an AI/manual operation.

## User workflow

Action completes or fails → receipt appears in chat/activity → inspect applied/skipped/preserved changes, versions, QA status, and undo/open controls.

## Functional rules

- Receipt is generated from actual execution and state diff, not model assertion.
- It names target project/video/clip, prior/new version, changed properties/intervals, locks, failures, QA status, and next actions.
- Partial success is explicit.
- Receipts remain retrievable with history.

## AI responsibilities

AI may translate structured results into concise user-friendly language.

## Deterministic responsibilities

State diff, identifiers, execution outcomes, links, QA aggregation, persistence, and undo target are deterministic.

## Dependencies

- F36
- F45

## Acceptance cases

1. Receipt matches actual state diff.
2. A skipped locked action is listed as skipped, not changed.
3. Failed render does not claim completion.
4. Undo control targets the correct prior version.

## Required tests

T1 diff/receipt schema; T2 execution outcome fakes; T3 chat/manual/repair receipts; accessibility checks.

## Non-goals

Freeform success messages without evidence.
