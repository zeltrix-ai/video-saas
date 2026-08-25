# F52 — Content Coverage and Duplicate Prevention

- **Domain:** discovery
- **Baseline status (2026-08-23):** partial

## Purpose

Return clips that cover meaningfully different moments and prevent near-identical candidates from consuming the user's limited count.

## User workflow

Candidate pool → compute temporal, transcript, semantic, speaker/topic/payoff overlap → cluster → select quality representatives with coverage goals → explain intentional similarities.

## Functional rules

- Exact/near temporal overlap and semantic duplication are separate signals.
- Quality gates precede diversity; diversity cannot promote a weak clip.
- Must constraints may intentionally narrow results; explain when uniqueness is impossible.
- Find more and A/B variants distinguish new content from deliberate variants.

## AI responsibilities

Embeddings/LLM may classify semantic equivalence, themes, and payoff differences.

## Deterministic responsibilities

Overlap math, clustering thresholds, coverage objective, tie-breaks, lineage, and exclusion sets are deterministic/versioned.

## Dependencies

- F08
- F13
- F15
- F40
- F41

## Acceptance cases

1. Paraphrased candidates with the same source/payoff do not occupy multiple ordinary result slots.
2. Three returned clips cover distinct valid ideas when available.
3. A/B variants remain grouped as variants, not new coverage.
4. A narrow source may return fewer with explanation.

## Required tests

T1 interval/similarity/clustering; T2 duplicate fixtures; T3 batch results; T4 human distinctness review.

## Non-goals

Forcing visual diversity when semantic content is duplicate or weak.

