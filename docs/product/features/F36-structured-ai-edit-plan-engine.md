# F36 — Structured AI Edit Plan Engine

- **Domain:** platform
- **Baseline status (2026-08-23):** missing

## Purpose

Turn AI intent into a versioned, inspectable, allowlisted plan that can be validated before any side effect.

## User workflow

Request plus context → model emits `EditPlan` → parse/schema validate → authorize/check bounds/locks/rules/compatibility → preview/confirm if required → execute tools.

## Functional rules

- Plan contains schema version, context references, actions, affected scopes/intervals, preserved properties, reason, assumptions, and confirmation requirement.
- Action types and parameters are allowlisted and versioned.
- Unknown fields/actions fail closed.
- The model cannot supply trusted ownership IDs or executable strings.

## AI responsibilities

Qwen maps user intent and evidence to typed actions and explanations.

## Deterministic responsibilities

Server creates context, validates schema/authorization/bounds/locks/policy/version, compiles safe tool calls, enforces idempotency, and records plan/outcome.

## Dependencies

- F37 (verified core-context capability under D021; publication context is not required)
- F41
- F45
- F48

## Acceptance cases

1. Valid plan executes the intended allowlisted action.
2. Unknown action, invalid timestamp, stale version, or lock conflict has zero side effects.
3. Plan preview accurately lists affected and preserved properties.
4. Same idempotency key cannot apply twice.
5. Model-supplied trusted identifiers or executable strings are rejected.
6. Successful execution creates the correct immutable F45 edit version with
   exact F37 core context and F48 component lineage.

## Required tests

T0 JSON schemas; T1 validator/property tests; T2 tool fakes and injection cases; T3 plan-to-render; security review.

## Current evidence (2026-08-24)

The complete functional contract and T0-T3 gates pass under
`qa/runs/20260824-f36-f38-specialist-plan-foundation`. The implementation uses
server-created context, a strict proposal schema, deterministic validation and
compilation, confirmation and idempotency controls, F45 immutable versions,
F58 jobs, and F48 lineage. T5/T6 remain unavailable, so the feature is
implemented rather than production-ready.

## Non-goals

Model-generated shell, SQL, FFmpeg, paths, URLs, or arbitrary code.
