# F06 — User Confirmation of Campaign Rules

- **Domain:** campaign
- **Baseline status (2026-08-23):** missing

## Purpose

Make the user the authority over which extracted campaign rules actually govern generation and editing.

## User workflow

Review proposed rules → edit category/scope/text → accept/reject individual rules → confirm version → active badge appears.

## Functional rules

- Confirmation identifies user, time, guideline source, extraction version, and final rule set.
- Material uncertainty must be resolved or explicitly accepted before activation.
- Rejected proposals remain audit-visible but unenforced.
- Only authorized roles may activate a campaign rule version.

## AI responsibilities

AI may explain a proposal or suggest clarification; it cannot confirm on the user's behalf.

## Deterministic responsibilities

The application manages approval state, permissions, immutable confirmed versions, and activation.

## Dependencies

- F05
- F37

## Acceptance cases

1. No rule is enforceable before confirmation.
2. Editing a proposal creates a user-authored confirmed rule with source lineage.
3. Unauthorized members cannot activate a version.
4. Generation snapshots the active confirmed version.

## Required tests

T1 state machine/roles; T2 persistence and concurrency; T3 review-confirm-generation flow.

## Current implementation evidence (2026-08-24)

The complete functional contract and required T0-T3 gates pass under
`qa/runs/20260824-f06-user-confirmation-campaign-rules`. Authorized owners,
administrators, and editors review immutable F05 proposals as Accepted,
Edited, or Rejected; material uncertainty must be resolved or explicitly
accepted before an atomic confirmation can activate a new immutable version.
Every version preserves the exact workspace, project/campaign, guideline,
extraction batch, proposal, confirmer/role, release, policy, and source lineage.
Optimistic active-pointer concurrency and request idempotency prevent stale or
duplicate activation. Generation and its processing job snapshot the exact
active confirmed version, so later changes cannot retarget existing work.

This status is implemented, not production-ready: multi-user staging/security
evidence (T5) and an executed production canary/rollback (T6) remain
unavailable. F05 also remains implemented rather than evaluated while its
independent human T4 review is pending.

## Non-goals

Silent auto-confirmation.
