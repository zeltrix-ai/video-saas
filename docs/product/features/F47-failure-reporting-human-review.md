# F47 — Failure Reporting and Human Review

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Expose truthful actionable failure states and route uncertain or high-impact cases to authorized human review.

## User workflow

Stage fails or confidence/rule demands review → typed user-safe message → diagnostics for authorized reviewer → retry, revise, review, or cancel action.

## Functional rules

- Separate user error, unsupported request, no qualifying result, retryable system failure, non-retryable failure, and needs-review uncertainty.
- Messages never expose secrets, unsafe paths, raw model prompts, or stack traces.
- Review item contains exact versions, evidence, severity, and requested decision.
- Human decision is attributable and does not silently retrain models.

## AI responsibilities

AI explains limitations and suggests safe alternatives from typed diagnostic facts.

## Deterministic responsibilities

Failure taxonomy, redaction, retryability, review queue, roles, decision storage, notifications, and state transitions are deterministic.

## Dependencies

- F41
- F45
- F58

## Acceptance cases

1. Unsupported edit is reported honestly.
2. Transient render failure offers safe retry.
3. Critical uncertain compliance finding routes to authorized reviewer.
4. User message and internal diagnostic have appropriate information boundaries.

## Required tests

T1 taxonomy/redaction/state; T2 injected failures; T3 user/reviewer flow; T5 chaos and authorization.

## Non-goals

Pretending a failed request succeeded.

