# F40 Frozen Multi-Niche Evaluation System — verification report

## Outcome

F40 is **implemented** at the repository's functional T0-T3 evidence tier.
It is not `evaluated` for model/clip quality and is not production-ready.

Run date: 2026-08-24 Asia/Dhaka  
Frozen manifest: `evals/manifests/f40-multi-niche-v1.json`  
Manifest SHA-256: `1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`

## Product decision

D020 records the approved removal of only F48 as an implementation prerequisite
of F40. F40's lineage, evidence, reproducibility, frozen-version, and rollback
requirements remain unchanged. The mechanically parsed 59-feature graph is now
acyclic and supports F40 → F41 → F58 → F37 → F45 → F48 → F36/F38 → F05.

## Acceptance evidence

| Acceptance case | Evidence | Result |
|---|---|---|
| Repeated unchanged run uses identical manifest | Champion and challenger both record `1A192B…59E4E`; mutation-lock unit test fails closed | Pass |
| Comparison includes slices and resources | 41 slice rows plus p50/p95/p99 latency, peak memory, local cost, quality deltas and failures | Pass |
| Subjective changes require paired human review | Versioned review schema, two-distinct-reviewer/blinded validator, and CLI no-review fail-closed T3 case | Pass |
| No train/test leakage | Source, creator and media-hash split validators plus training-registry overlap tests | Pass |
| Provenance and governance | Six CC0 synthetic sources; customer-data flag false; incomplete customer authorization/retention/deletion fails closed | Pass |
| Required coverage | Six niches, four language states, four duration buckets, six media types, 0/1/2 speakers, three aspect ratios, four audio and six visual difficulty states, no-good and all three splits | Pass |
| Real deterministic execution | Six actual MP4 files (2,365,526 bytes total) probe against frozen duration/orientation/stream/no-good labels twice | Pass |
| Versioned artifacts and lineage | Manifest/result/comparison/review schemas; result cases retain case/source/creator/split IDs and environment | Pass |

## Final metrics

- Champion: 6/6, pass rate 1.0, p50 72.635 ms, p95 82.654 ms,
  p99 84.935 ms, peak traced memory 2,142,485 bytes, local cost USD 0.
- Challenger: 6/6, pass rate 1.0, p50 69.115 ms, p95 77.442 ms,
  p99 77.992 ms, peak traced memory 2,142,485 bytes, local cost USD 0.
- Comparison: 41 slices, zero critical regressions, objective human-review state
  explicitly `not_required`, promotion gate `pass`.

## Test results

- T0 product specifications/dependencies: 7/7.
- T0 F40 static: 15/15.
- T0 regressions: guideline 20/20, project 22/22, video context 26/26,
  confirmed fixes 11/11, foundation/PWA 17/17.
- T0 syntax/data: JavaScript 1/1, PHP 37/37, Python 4/4, JSON 12/12,
  PowerShell 2/2.
- T1: PHP 6/6; Python 40/40, including F40 11/11.
- T2: Python 10/10, including F40 2/2 actual-media components; 99/99
  MariaDB tables passed `mysqlcheck`.
- T3 F40: 8/8.
- T3 regressions: exact-video 27/27, F04 guideline 28/28, project management
  25/25, concurrency/races 5/5.
- Final failed assertions: 0. No skips.

## Preliminary failures retained

1. Expected red tests failed because `clip_saas.evaluation` and the F40 CLI did
   not exist before implementation.
2. The first coverage-unit mutation removed a case and correctly hit the
   minimum-six-cases gate before the intended coverage gate. The test mutation
   was corrected to preserve six cases while removing one coverage value.
3. A new untrusted-schema regression first failed because the error message did
   not identify the schema boundary; result and review validation were then made
   strict and the message corrected. The final unit suite passes 11/11.

## Files and database

- Canonical docs: D020, F40 dependency text, roadmap, catalog, and baseline
  addendum.
- Validation: `scripts/validate_product_specs.ps1` now rejects unknown,
  self-referential, and cyclic dependencies.
- Evaluation runtime: `src/clip_saas/evaluation.py` and
  `scripts/run_f40_evaluation.py`.
- Frozen artifacts: F40 manifest/lock, four JSON schemas, six MP4 sources, six
  label files, training registry, and deterministic generation recipe.
- Tests: F40 static, unit, component, and mini end-to-end suites.
- Database migrations: none. The evaluation foundation is an immutable
  repository/QA artifact system; the live application schema remains 99 tables.

## Status and limitations

- **F40 — implemented:** complete functional acceptance and local T0-T3 gates
  pass.
- **F41 — missing:** no product-wide gate registry or enforced promotion state
  machine was added.
- F37/F38/F45/F48/F58 retain their documented Partial statuses.
- This technical synthetic v1 corpus validates the evaluation machinery and
  coverage contract. It is not evidence that Qwen/ClipRank makes good subjective
  clip choices. Prompt/model/ranker/render changes must create an appropriate
  new frozen, legally usable golden/hard-case manifest and run required T4 plus
  actual paired human review.
- T5 staging and T6 canary/production evidence are unavailable.

## Rollback and next slice

The rollback image is `database-pre-slice.sql`, SHA-256
`DFC693980EA25F267598558A040118155F7670B38B7F0683D0F3F46228DCB13B`.
No database migration was applied, so ordinary rollback is source/file reversal
using `ROLLBACK_TARGET.md`; destructive database restoration is unnecessary.

The next dependency-complete slice is **F41 — Measurable Quality Release
Gates**. Stop before F41 in this turn.
