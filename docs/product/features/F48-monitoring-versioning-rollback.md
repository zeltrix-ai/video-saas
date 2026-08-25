# F48 — Monitoring, Versioning, and Rollback

- **Domain:** platform
- **Baseline status (2026-08-23):** partial

## Purpose

Observe quality and operations by exact component version and safely return to a known good production configuration.

## User workflow

Runs emit versioned telemetry → dashboards/alerts show failures, latency, resources, quality proxies, and slices → incident identifies version → pause/rollback → verify recovery.

## Current verified status (2026-08-24)

Implemented at T0-T3 under
`qa/runs/20260824-f48-monitoring-versioning-rollback`. This is not a
production-ready claim: multi-user staging alert/rollback drills and an executed
production canary remain unavailable.

## Functional rules

- Track model, prompt, schema, policy, guideline, creative library, renderer, dependency, hardware, and dataset versions where applicable.
- Record explicitly unavailable or not-applicable version data; never fabricate lineage.
- Emit structured, schema-versioned telemetry. Telemetry avoids sensitive source content by default and follows deterministic authorization and retention policy.
- Maintain immutable component versions, approved release bundles, and one authoritative workspace release pointer for new work.
- Every promoted component and release bundle has a known rollback target. Promotion, pause, recovery, and rollback require an authorized owner or administrator, optimistic pointer concurrency, a stable idempotency identity, and immutable audit evidence.
- Pause deterministically blocks new work without rewriting existing jobs. Rollback changes the approved path for new work only; in-flight jobs, edit history, renders, and historical artifacts retain the release snapshot captured when they were created.
- Alerts use predeclared thresholds, failure rates, and distinct input identities so repeated failure of one invalid or unusually difficult input is not mislabeled as a systemic incident.

## AI responsibilities

AI may cluster or summarize incidents but cannot promote versions, change release pointers, erase evidence, or execute pause, recovery, or rollback.

## Deterministic responsibilities

Structured events, version completeness, metrics, alert thresholds, version registry, release pointer, lineage snapshots, authorization, rollback operations, audit, and retention are deterministic.

## Dependencies

- F41
- F45
- F58

## Acceptance cases

1. A failed release can be traced to its exact versions.
2. Rollback restores the prior path for new jobs.
3. Existing jobs and artifacts retain their original lineage after rollback.
4. Historical renders remain reproducible within declared constraints.
5. Alerts distinguish systemic failure from one bad input.
6. Unauthorized users cannot view sensitive telemetry or perform promotion, pause, recovery, or rollback.
7. F41, F45, F58, and the consumed F37 core context remain regression-green.

## Required tests

T0 version completeness, schemas, dependency/documentation consistency, and security checks; T1 event, alert, pointer, rollback, lineage, retention, and authorization rules; T2 telemetry, registry, alert, rollback, migration, and clean-schema tests; T3 upload/generation/edit/render lineage plus promotion, pause, rollback, historical-lineage, authorization, and browser workflow. T5 requires alert and rollback drills; T6 requires a canary and verified rollback execution.

## Non-goals

Claiming bitwise equivalence across GPU/runtime versions.
