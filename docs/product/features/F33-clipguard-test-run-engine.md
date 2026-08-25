# F33 — ClipGuard Automated Test-Run Engine

- **Domain:** qa
- **Baseline status (2026-08-23):** partial

## Purpose

Orchestrate a private test render and all required checks before an output is presented as Ready.

## User workflow

Edit version submitted → private render → technical suite → semantic/compliance suite → aggregate decision → Ready, repair, Needs review, or Failed.

## Functional rules

- Check requirements derive from render preset, features used, campaign rules, and risk level.
- A missing required check is not a pass.
- Results identify checker version, evidence, severity, repairability, and timing.
- Only a passing immutable render output can become Ready.

## AI responsibilities

Visual-language and semantic evaluators may assess readability, subject focus, context, truthfulness, and rule meaning.

## Deterministic responsibilities

Job orchestration, required-check matrix, media probes, result aggregation, state transitions, attempt limits, and artifact promotion are deterministic.

## Dependencies

- F27
- F41
- F48
- F58

## Acceptance cases

1. Known corrupt output is withheld.
2. A valid output runs every required check and becomes Ready.
3. Missing semantic checker routes according to declared fail-closed policy.
4. QA results remain attached to the exact render.

## Required tests

T1 state/check aggregation; T2 known-good/bad fixtures; T3 private-render lifecycle; T5 chaos, concurrency, and timeout.

## Non-goals

Claiming one model glance proves technical validity.
