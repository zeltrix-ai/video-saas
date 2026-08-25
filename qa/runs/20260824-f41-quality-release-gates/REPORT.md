# F41 Measurable Quality Release Gates — verification report

## Outcome

F41 is **implemented** at the repository's functional T0-T3 evidence tier.
It is not `evaluated` and is not production-ready.

Run date: 2026-08-24 Asia/Dhaka  
Gate registry: `qa/gates/quality-gate-registry.v1.json`  
Registry SHA-256: `16E7717DC179AE8895BCA355F1519F7920147EE8C5B47AF4D7A6C4C3D7C2AA09`  
F40 manifest SHA-256: `1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`

## Previous-slice verification

F40 was not accepted from its summary alone. All hashes listed in its saved
`CHECKSUMS.sha256` matched current source/artifacts; canonical dependency checks
passed 7/7; fresh F40 static, unit, component, and real-media mini-E2E checks
passed 15/15, 11/11, 2/2, and 8/8. New execution evidence is isolated under
`qa/runs/20260824-f40-reverification`.

## Implemented behavior and acceptance evidence

| F41 acceptance case / invariant | Evidence | Result |
|---|---|---|
| Critical regression blocks despite higher average | Unit mutation raises average to 0.99 while one critical regression blocks | Pass |
| Evaluated requires frozen inputs | Missing manifest identity and T4 both block | Pass |
| Complete report dimensions | Decision retains quality, failure slices, p50/p95/p99 latency, peak memory, and cost | Pass |
| Catalog cannot exceed evidence | Frozen index audit blocks an `evaluated` catalog row backed only by T0-T3 | Pass |
| Complete gate metadata | Seven frozen gates each name metric, comparator/threshold, slice, artifact, owner, criticality, and rollback | Pass |
| Threshold immutability/time order | Registry is hash locked; evidence predating `frozen_at` blocks | Pass |
| Promotion permission | Non-human or non-allowlisted roles fail closed | Pass |
| Subjective review boundary | Required subjective evidence without paired human review blocks | Pass |
| Evidence identity and safety | Unknown envelope fields, unsafe paths, broken hashes, wrong manifest/registry, and missing rollback fail closed | Pass |
| Real executable workflow | Fresh six-video F40 champion/challenger → evidence envelope → seven-gate approved decision → 59-feature catalog audit | Pass 8/8 |

The final real technical probe passed 6/6 with 41 reported slices, zero critical
regressions, p50/p95/p99 53.243/59.338/60.716 ms, 2,142,485 bytes peak traced
memory, and USD 0 local cost. This is machinery evidence, not subjective Qwen or
ClipRank quality evidence.

## Final test results

- T0 canonical/product static: product specifications 7/7; F41 15/15; F40
  15/15; guideline 20/20; project 22/22; video context 26/26; confirmed fixes
  11/11; foundation 17/17.
- T0 syntax/data: JavaScript 1/1; PHP 37/37; Python compile 6/6; JSON 12/12;
  PowerShell parse 3/3.
- T1: Python 51/51, including final F41 11/11; PHP 6/6.
- T2: Python 12/12, including F41 2/2; MariaDB `mysqlcheck` 99/99 tables.
- T3: F41 8/8; exact-video 27/27; guideline 28/28; project management
  25/25; local concurrency/races 5/5.
- Final failed assertions: 0. Skips: 0.

## Failures retained

1. Preimplementation F41 unit/component tests failed because the module was
   absent. This was the expected red baseline.
2. The first implementation rejected a valid raw evidence index because the
   runtime-hash validator required its optional internal hash. The existing
   catalog test exposed it; the validator now accepts exactly the persisted or
   loaded shape.
3. Inspection found that two different evidence payloads produced the same
   decision ID. A red regression was added before including the evidence hash
   in deterministic decision identity.
4. The first guideline regression had 5/28 failures because the background
   daemon raced its deliberately one-shot worker. The failed evidence is
   retained. After stopping that competing daemon, the unchanged source passed
   28/28; the worker was restored after verification.

## Partial-feature review and dependencies

- F37 remains Partial: verified project/video/clip/guideline/job context is
  preserved, but publication context waits for F55 and its dependency chain.
- F58 remains Partial: F41 now satisfies its prerequisite, but full queue
  claiming, cross-job leases/heartbeats, cancellation, retry/backoff,
  checkpoints/resume, dead-letter/review routing, reconnect, resource limits,
  and audit remain the next bounded slice.
- F45 remains Partial until complete F37 is available; F48 remains Partial
  until F41, complete F45, and F58 are available; F38 remains Partial until
  complete F37/F48/F58 and its remaining typed stages exist.
- No other Partial feature gained all of its dependencies from F41 alone.

## Files and database

The slice adds the F41 Python gate engine and CLI; four schemas; immutable gate
registry and two evidence-index versions; deterministic fixtures; T0/T1/T2/T3
tests; and this QA package. The catalog, roadmap, and baseline audit now record
the verified F41 status.

Database migrations: **none**. The live schema remains 99 validated tables.

## Status, limitations, rollback, and next slice

- **F41 — implemented:** all functional acceptance cases and required local
  T0-T3 gates pass.
- **F40 — implemented:** independently reverified; unchanged.
- **F37/F38/F45/F48/F58 — partial:** unchanged for the exact missing contracts
  above.
- T5 staging authorization/load/chaos and T6 canary/rollback execution are not
  available. F41 is therefore neither evaluated nor production-ready.

Rollback uses source/file reversal described in `ROLLBACK_TARGET.md`. The
pre-slice database image SHA-256 is
`1CE641F5A6B22BEBBA0C92B414F31F883AFB08972F28BEA3808C27BC4FE1866F`;
no database restore is needed.

The recommended next dependency-complete slice is **F58 — Reliable Job
Management**. F58 was not started in this turn.
