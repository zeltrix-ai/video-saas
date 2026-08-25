# F49 — Staged Release System

- **Domain:** qa
- **Baseline status (2026-08-23):** missing

## Purpose

Promote changes gradually through the required evidence tiers instead of exposing all users to unverified behavior.

## User workflow

Local change → T0/T1 → T2 → T3 → affected T4 → T5 staging → shadow/canary T6 → full promotion or rollback.

## Functional rules

- Required tiers depend on change type as defined in `AGENTS.md`.
- Promotion decisions record evidence, approver, scope, versions, and rollback.
- Canary exposure and stop conditions are predeclared.
- A failed gate cannot be bypassed by renaming the change documentation-only.

## AI responsibilities

AI may assist analysis and monitoring; subjective promotion still requires human review.

## Deterministic responsibilities

Pipeline gates, artifact checks, environment promotion, feature flags, canary assignment, alerts, rollback, and audit are deterministic.

## Dependencies

- F40
- F41
- F48
- F58

## Acceptance cases

1. Prompt/model change cannot promote without T4 and paired human review.
2. Backend/media change passes T0-T3 before merge and affected T4/T5 before release.
3. Canary breach triggers documented stop/rollback.
4. Promotion links to complete run evidence.

## Required tests

T0 pipeline configuration; simulated pass/fail gates; T5 deployment drill; T6 canary/rollback rehearsal.

## Non-goals

One-click unreviewed production release.

