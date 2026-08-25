# F57 — A/B Clip Variants

- **Domain:** learning
- **Baseline status (2026-08-23):** missing

## Purpose

Create controlled variants of one clip to compare hooks, boundaries, captions, layouts, CTAs, or other declared variables.

## User workflow

Choose master → select one test variable and alternatives → create linked variants → QA/approve → publish under experiment assignment → compare attributed outcomes.

## Functional rules

- An experiment declares hypothesis, primary metric, population/platform, time window, stopping rule, and changed variables.
- Prefer one meaningful variable at a time; multi-variable tests are explicitly labeled.
- Variants share source/master lineage and remain separately versioned/approved.
- No automatic winner claim before minimum evidence and declared analysis.

## AI responsibilities

AI may propose evidence-grounded variants and summarize results with uncertainty.

## Deterministic responsibilities

Variant lineage, diff validation, assignment, publication identity, metric attribution, statistical summary, stopping, and winner selection permissions are deterministic.

## Dependencies

- F19
- F26
- F29
- F40
- F41
- F55
- F56

## Acceptance cases

1. A hook test changes only the hook and unavoidable dependent render state.
2. Outcomes cannot leak between variants.
3. Premature/underpowered results display uncertainty.
4. Winner promotion is recorded and reversible.

## Required tests

T1 diff/assignment/attribution; T2 experiment fixtures; T3 create-review; T5 publishing experiment; analysis validation.

## Non-goals

Misrepresenting observational differences as controlled experiments.

