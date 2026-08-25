# F14 — Directed Discovery Constraints

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Let users tell the AI what clips to find using explicit Must, Prefer, Avoid, and Never semantics.

## User workflow

Open generation instructions → add free text or structured chips → review interpreted constraints → generate → inspect per-candidate satisfaction.

## Functional rules

- Must and Never are hard constraints; Prefer and Avoid affect ranking.
- The interpreted constraint plan is visible and editable before expensive generation when meaning is uncertain.
- Campaign rules outrank ordinary preferences; direct conflicts block or clarify.
- Negation is preserved; it cannot be dropped during prompt compression.

## AI responsibilities

Qwen translates natural language into allowlisted predicates, scopes, and evidence queries.

## Deterministic responsibilities

Schema validation, precedence, conflict checks, rule evaluation, and candidate annotations are deterministic.

## Dependencies

- F06
- F08
- F36
- F41

## Acceptance cases

1. “Must include speaker A; never mention price” filters correctly.
2. “Prefer funny moments” changes ranking without becoming mandatory.
3. Conflict with a campaign prohibition triggers clarification/block.
4. Every result explains hard-constraint satisfaction.

## Required tests

T1 precedence/negation/parser; T2 adversarial prompts; T3 generation outcomes; T4 intent accuracy human review.

## Non-goals

Arbitrary unsupported editing commands in discovery fields.

