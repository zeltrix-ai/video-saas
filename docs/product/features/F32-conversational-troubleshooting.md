# F32 — Conversational Troubleshooting and Intent-to-Edit

- **Domain:** chat
- **Baseline status (2026-08-23):** missing

## Purpose

Translate natural, implied, corrective, and negative feedback into safe explainable clip edits.

## User workflow

User reports problem or desired change → agent inspects current state → interprets intent and locks → clarifies only material ambiguity → previews structured plan → apply/verify/receipt/undo.

## Functional rules

- Statements like “the captions cover her face” map to typed diagnosable properties, not generic regeneration.
- Negative instructions become request locks.
- Permission mode controls whether safe actions auto-apply or require confirmation.
- The agent verifies postconditions and never equates tool success with user-goal success.
- Users can choose Show me how for manual guidance or Do it for me.

## AI responsibilities

The agent performs intent classification, diagnosis, plan composition, explanation, and limited recovery reasoning.

## Deterministic responsibilities

Tool allowlist, plan validation, confirmation, locks, execution, postcondition checks, receipts, versions, and undo are deterministic.

## Dependencies

- F18
- F31
- F36
- F45
- F46
- F47

## Acceptance cases

1. “Move captions up; do not change anything else” changes only placement.
2. “This crop feels wrong” yields focus/layout diagnosis and a previewable plan.
3. Ambiguous “make it better” triggers bounded recommendations or clarification.
4. Tool failure produces a truthful failure state.

## Required tests

T1 intent-to-action/negation/permissions; T2 tool simulation; T3 conversation-edit-undo; T4 human task-success/adversarial review.

## Non-goals

Unbounded autonomous editing.
