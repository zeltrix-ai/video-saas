# Feature specification template

Copy this structure when a retained feature is split or a newly approved feature receives an ID. Do not add an ID without updating the manifest, catalog, roadmap, QA matrix where applicable, and decision log.

```markdown
# Fxx — Feature title

- **Domain:** domain
- **Baseline status (YYYY-MM-DD):** missing | partial | implemented | evaluated | production-ready

## Purpose

The user or system problem and intended outcome.

## User workflow

Entry → decisions → visible result → recovery.

## Functional rules

- Required behavior and invariants.
- Permission, version, scope, and state rules.
- Important failure and edge-case behavior.

## AI responsibilities

Interpretation, recommendation, synthesis, or evaluation the model may perform.

## Deterministic responsibilities

Identity, authorization, schema, bounds, state, persistence, execution, validation, and audit owned by application code.

## Dependencies

- Fxx dependency or shared platform contract.

## Acceptance cases

1. Happy path with observable outcome.
2. Boundary or failure case.
3. Authorization/version/concurrency case.
4. Recovery or abstention case.

## Required tests

Applicable T0-T6 tiers, fixtures, metrics, slices, human review, and rollback evidence.

## Non-goals

Explicitly excluded adjacent behavior.
```
