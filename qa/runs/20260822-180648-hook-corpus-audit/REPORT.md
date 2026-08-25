# Clip SaaS hook corpus audit and reasoning-layer build

## Identity

- Run ID: `20260822-180648-hook-corpus-audit`
- UTC start: `2026-08-22T18:06:48Z`
- Operator/agent: Codex
- Hypothesis: The supplied corpora contain useful niche vocabulary and hook-family structure but substantial surface-template repetition; extracting family logic, evidence requirements, and niche moment profiles will be safer and more reusable than prompting from raw hooks.
- Intended decision: Admit the corpus as an unverified retrieval reference only if it parses cleanly and the generated reasoning layer preserves niche coverage without treating raw rows as performance labels.
- Champion baseline: No implemented hook corpus ingestion or niche-reasoning knowledge base.
- Challenger: Versioned audit plus family-reasoning and niche-profile knowledge base.

## Frozen inputs

- Evaluation manifest: `evals/manifests/hook_corpus_2026_v1.json`
- Manifest SHA-256: `C658B894CCF7627646CC5FCDA662C391E9177196DF53F48D1D1471B61741A284`
- Taxonomy basis: supplied pack claims 25 categories / 237 niches; audited counts will be recorded rather than trusted.
- Model: no foundation model or embedding model used in this deterministic audit.
- Runtime: Python standard library and deterministic JSON/CSV processing.

## Falsifiable acceptance cases

1. Both 200k representations parse and contain the same ordered records after type normalization.
2. Required columns are present and missing-value rates are reported.
3. Actual category, niche, family, platform, exact-hook, and normalized-template counts are measured.
4. Mechanical template concentration and obvious grammar risks are reported, not hidden.
5. The reasoning layer contains logic, evidence requirements, and failure modes rather than name-swapped hook sentences.
6. Every audited niche receives a profile grounded in its supplied source content, clipping style, AI signals, and moment signals.
7. Raw corpus rows remain marked unverified and are never promoted as training labels or guaranteed winning hooks.
8. Unit tests cover normalization, evidence-aware family selection, and unsupported-family rejection.

## Planned gates

| Gate | Threshold or invariant | Result | Pass? |
|---|---|---|---|
| Input integrity | Frozen hashes match; files parse | All source hashes matched | Yes |
| CSV/JSONL parity | 0 normalized record mismatches | 0 across 200,000 rows | Yes |
| Coverage | Report all actual categories/niches/families/platforms | 25 / 237 / 25 / 3 | Yes |
| Reasoning quality | Every family has logic, evidence, and failure modes | 25 validated definitions | Yes |
| Niche profiles | One validated profile per actual niche | 237 unique profiles; none contains a raw hook field | Yes |
| Truthfulness | Unverified corpus status preserved; unsupported claims rejected | Reference-only policy plus evidence filter | Yes |
| Tests | All new T0/T1 tests pass | 7 unit + 4 component passed | Yes |

## Results

- The 200k CSV and JSONL match record-for-record.
- 110,655 normalized hook sentences are unique; 89,345 rows are exact duplicates.
- 22,003 surface structures remain after replacing conditioned moments and numbers, for an 88.9985% reuse ratio.
- The top 30 structures cover 15.8365% of all rows.
- At least 1,859 rows carry a likely singular/plural grammar risk.
- All 237 niches contain all 25 families, and all 237 niches are assigned to exactly one platform. These fields represent generated allocation rather than validated niche/platform performance.
- The small pack's Tier A/B field has no supplied analytics and remains an annotation only.
- The Shopify regression selects Result First, Specificity, Challenge/Test, and Educational Value from verified evidence rather than copied wording.
- Consecutive full rebuilds produced identical hashes for all three derived data artifacts.

## Decision

- [x] Accept challenger
- [ ] Reject challenger
- [ ] Investigate; no promotion

Reason: Admit the challenger as an **unverified reasoning and retrieval reference only**. Do not use raw frequency, platform assignment, or strength tier as performance weights, and do not use this corpus as training labels. The rollback target is the pre-existing narrow `config/cliprank-hook-rules.json` behavior without the new knowledge-base reference.
