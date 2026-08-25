# F27 — Campaign Compliance Verification

- **Domain:** campaign
- **Baseline status (2026-08-23):** missing

## Purpose

Evaluate candidates and final edits against the exact confirmed campaign version that governs them.

## User workflow

Candidate/edit ready for check → rule engine evaluates evidence and output → per-rule Pass/Fail/Needs review → critical failure withheld → user sees actionable explanation.

## Functional rules

- Mandatory and Prohibited rules are hard gates; Preferred/Avoid contribute advisory findings unless explicitly promoted.
- Compliance runs on candidate content and rendered output where visual/audio evidence is needed.
- Every finding names rule version, scope, evidence, checker version, and confidence.
- Uncertain critical rules route to human review rather than pass.

## AI responsibilities

AI evaluates semantic rules that deterministic predicates cannot cover and explains evidence.

## Deterministic responsibilities

Exact predicates, version/scope resolution, output OCR/audio facts, result storage, hard-gate aggregation, and permissions are deterministic.

## Dependencies

- F06
- F07
- F09
- F36
- F41

## Acceptance cases

1. A prohibited word/claim causes a hard fail.
2. A Preferred rule produces advice without blocking unless configured otherwise.
3. Rechecking against a new version creates a separate result.
4. A missing critical checker cannot yield Ready.

## Required tests

T1 rule matrix/versioning; T2 known-pass/fail fixtures; T3 final-render compliance; T4 human false-pass/false-fail review.

## Non-goals

Legal certification or guaranteed regulatory compliance.
