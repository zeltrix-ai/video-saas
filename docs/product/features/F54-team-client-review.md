# F54 — Team and Client Review

- **Domain:** review
- **Baseline status (2026-08-23):** partial

## Purpose

Allow authorized editors, managers, and clients to review exact clip versions through comments, change requests, approvals, and notifications.

## User workflow

Invite/assign role → share project or review link → reviewer opens exact version
→ comment with timestamp/region and optional review category/rating → approve,
reject, or request changes → editor resolves → original feedback and resolution
remain auditable.

## Functional rules

- Roles define view, comment, edit, approve, publish, and administration permissions.
- Comments and approvals attach to immutable versions and optional timestamps/regions.
- A changed version invalidates or supersedes approval according to workflow.
- External/client access is scoped, expiring/revocable where used, and cannot expose unrelated workspace data.
- Review feedback follows `../FEEDBACK_AND_LEARNING_CONTRACT.md`; its original
  text, target version, author, and consent state cannot be silently repurposed
  as shared training data.
- Resolution and triage append state changes without rewriting the submitted
  review.

## AI responsibilities

AI may summarize review threads or convert approved feedback into a draft EditPlan requiring normal validation.

## Deterministic responsibilities

Invitations, roles, share tokens, version identity, comments, approval state, notifications, audit, and revocation are deterministic.

## Dependencies

- F29
- F37 (verified core-context capability under D021; review does not require publication context)
- F45
- F47
- F58

## Acceptance cases

1. Client viewer cannot edit or see unrelated projects.
2. Timestamp comment opens the right moment/version.
3. New edit does not inherit stale approval silently.
4. Resolved feedback remains auditable.
5. Duplicate review submission is idempotent, and absent training consent keeps
   the review out of shared-learning datasets.

## Required tests

T1 role/approval/review-state and consent separation; T2
authorization/token/idempotency fixtures; T3
invite-comment-approve-change-resolve; T5 security/concurrency/abuse.

## Non-goals

Public unrestricted sharing.
