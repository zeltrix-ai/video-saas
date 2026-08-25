# F07 — Guideline Conflicts and Versioning

- **Domain:** campaign
- **Baseline status (2026-08-23):** missing
- **Current status (2026-08-24):** implemented at T0-T3; not evaluated or production-ready

## Purpose

Detect contradictory rules and preserve predictable behavior when campaign instructions change.

## User workflow

Extraction/edition creates rules → conflict detector groups conflicts → user chooses precedence or edits → confirm new version → optionally revalidate existing clips.

## Functional rules

- Mandatory versus Prohibited conflicts block activation until resolved.
- Project, platform, video, and clip scopes have explicit precedence recorded in policy.
- Under D022, specificity increases `project < platform < video < clip`. A matching more-specific rule overrides only an overlapping rule for the same exact target context and governed subject, predicate, or constraint.
- Equal-specificity contradictions never use recency, category ordering, confidence, model preference, or hidden precedence; they remain blocking until an authorized user creates a resolved immutable child version.
- New versions do not silently mutate past candidates or edits.
- Revalidation creates a new compliance result against the chosen version.

## AI responsibilities

AI explains semantic conflicts and proposes resolutions without deciding material campaign intent.

## Deterministic responsibilities

A rule engine handles exact duplicate, mutually exclusive, scope, and version conflicts and stores the user's resolution.

## Dependencies

- F05
- F06

## Acceptance cases

1. Contradictory duration rules block activation.
2. A platform-specific exception resolves predictably against a project default.
3. Old clips retain their original governing version until revalidated.
4. Conflict decisions are visible in audit history.

## Required tests

T1 precedence/conflict matrix; T2 version concurrency; T3 activation and revalidation.

## Non-goals

Overwriting historical rules.

## Current implementation evidence

The bounded F07 implementation is verified under
`qa/runs/20260824-f07-guideline-conflicts-versioning/`. It stores immutable,
idempotent scans, conflicts, user resolutions, resolution items, and explicit
revalidation results. Confirmation creates history but does not activate a
version with unresolved blocking conflicts. The deterministic D022 engine
detects exact duplicates, mutually exclusive rules, Mandatory/Prohibited
conflicts, disjoint numeric and duration constraints, target-scope overlap,
and version changes. Authorized resolution creates and activates a new
immutable child version with optimistic concurrency; stale and concurrent
losers fail closed. Existing generation work retains its original governing
version and explicit revalidation appends a new result without overwriting it.

The responsive web workflow distinguishes blocking/advisory, unresolved/user
resolved, superseded, active/historical versions, and revalidation states.
Semantic compliance evaluation remains owned by F27; F07 revalidation records
exact selected-version lineage and an honest `needs_review` result rather than
fabricating compliance. T4 evaluation, T5 multi-user staging, and T6 canary and
rollback execution remain unavailable.
