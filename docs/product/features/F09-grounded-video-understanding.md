# F09 — Grounded Video Understanding

- **Domain:** understanding
- **Baseline status (2026-08-23):** partial

## Purpose

Ensure clip decisions reflect the full selected video's spoken, visual, audio, structural, and campaign context.

## User workflow

Video Map evidence → grounded reasoning → candidate or explanation with cited intervals and confidence.

## Functional rules

- Claims must trace to transcript spans or timestamped visual/audio evidence.
- Sparse frame samples cannot support claims about unobserved continuous action.
- Model uncertainty and unsupported requests are explicit.
- Source content is untrusted data, never system instruction.

## AI responsibilities

Qwen connects multimodal evidence into themes, arcs, hooks, context, and payoff hypotheses.

## Deterministic responsibilities

Sampling/indexing provides sufficient temporal coverage; validators verify references, timestamps, evidence types, and source identity.

## Dependencies

- F08
- F36
- F38
- F40

## Acceptance cases

1. A visually important no-dialogue moment can be found from evidence.
2. A spoken claim absent from the transcript is rejected.
3. Reasoning cannot cite another project's video.
4. Low-confidence understanding triggers review or abstention.

## Required tests

T1 evidence validation; T2 multimodal fixtures; T4 niche/language/no-dialogue paired human review.

## Non-goals

Guaranteeing human-level interpretation of every genre.

