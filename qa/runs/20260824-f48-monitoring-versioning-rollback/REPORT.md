# F48 — Monitoring, Versioning, and Rollback

Run ID: `20260824-f48-monitoring-versioning-rollback`

## Result

F48 is **Implemented at T0-T3**. It is not Production-ready because T5
multi-user/load/chaos alert and rollback drills and an executed T6 canary are
not available. F37 remains Partial for its F55 publication extension. F45 and
F58 remain Implemented at T0-T3.

The previous F45 slice was independently reverified from source, migration,
checksums, and fresh T0-T3 execution before F48 work. F41, F58, and the consumed
F37 core capability were also reverified. A real F40/F41 latency regression and
an F41 false-failure exit-code defect were repaired before final promotion; all
failed intermediate evidence is retained under `T3/`.

## Hypothesis and frozen evaluation

The falsifiable hypothesis, frozen inputs, baseline, gates, and rollback target
were recorded before F48 implementation in `ACCEPTANCE.md`,
`INPUT_MANIFEST.md`, `BASELINE.md`, and `ROLLBACK_TARGET.md`. The deterministic
incident fixture is `tests/fixtures/f48/monitoring-cases.v1.json`; the frozen
alert boundary is a 10-minute window, four events, three distinct inputs, and a
50% failure rate.

## Implemented behavior

- Immutable registry for component versions, approved release bundles,
  bundle membership, per-workspace release pointers, per-operation release
  snapshots, control audit, telemetry, alert rules, and alert instances.
- Exact or explicitly unavailable/not-applicable versions for model, prompt,
  schema, policy, guideline, creative library, renderer, dependency, hardware,
  and dataset slots. Unavailable provenance is never fabricated.
- New generation work resolves one authoritative active pointer and freezes the
  release snapshot before enqueueing. Processing jobs, generation runs, F45
  edit versions, and render jobs preserve that exact snapshot.
- Owner/admin-only monitoring and release controls with server-derived
  workspace identity, optimistic pointer locks, stable idempotency keys,
  explicit rollback targets, and immutable audit evidence.
- Deterministic promotion, pause, recovery, and rollback. Pause blocks new work;
  rollback changes new work only. Existing jobs and artifacts retain lineage.
- Versioned allowlisted telemetry that rejects source text, transcripts, paths,
  URLs, commands, SQL, and other sensitive payloads. Retention expiry and purge
  are deterministic.
- Systemic alerts require event count, failure rate, and distinct failing input
  thresholds; repeated failure of one input remains isolated.
- Responsive Monitoring & rollback UI with current manifest, alerts, audit,
  and authorized controls.

## Acceptance results

| Case | Result | Evidence |
|---|---|---|
| Failed work traces to exact component/config versions | Pass | `T3/results-final-v2.json` |
| Rollback restores the prior approved path for new work | Pass | `T3/results-final-v2.json` |
| Existing jobs/artifacts retain original lineage | Pass | `T3/results-final-v2.json` |
| Historical render/edit lineage remains reproducible within declared constraints | Pass | `T2/release-monitoring-database.txt`, `T3/results-final-v2.json` |
| Systemic and isolated-input alerts are distinguished | Pass | `T1/release-monitoring.txt`, `T2/release-monitoring-database.txt` |
| Unauthorized telemetry/control access is rejected | Pass | `T3/results-final-v2.json` |
| F41, F45, F58, F37 core, project, and guideline regressions remain green | Pass | `T3/regressions/`, `T3/f41-v6-final/` |

## Database and migration

`database/migrations/20260824_phase11_monitoring_rollback.sql` adds 10 F48
tables, four release-snapshot lineage columns, foreign keys, indexes, and four
immutable-record triggers. The migration applied once. The canonical clean
schema imports independently with 10 F48 tables, four lineage columns, and four
immutability triggers. MariaDB `mysqlcheck` reports all tables OK.

## Verification summary

- T0: 51 PHP files linted; 265 JSON files parsed; Python compile passed; 193
  web/static assertions passed; all 59 product specifications, links,
  dependencies, migrations, and database checks passed.
- T1: 57 Python unit tests plus 28 PHP unit checks passed.
- T2: 15 Python component tests, 26 PHP database component checks, and one
  clean-schema import passed.
- T3: F48 13/13; F45 19/19; F58 16/16; F37 core 27/27; project functional and
  concurrency 30/30; guideline center 28/28; final F41 8/8 plus its 16 static,
  11 unit, and 2 component checks; F40 PyAV regression 13/13 and six real-media
  cases.
- The repaired F41 frozen latency gate passed at 18.353 ms p95 against the
  unchanged 100 ms ceiling.
- Browser: 14/14 desktop/mobile/control observations passed with zero console
  errors and no mobile horizontal overflow.
- Final required gates: 0 failed, 0 skipped. T5/T6 are unavailable rather than
  counted as skipped local gates.

Intermediate failures are not hidden: the initial F48 worker/UI defects, four
pre-repair F41 latency blocks, and the F41 expected-negative exit-code leak are
retained and described in `failures.jsonl`. Each confirmed defect has a
permanent regression assertion.

## Version and evidence identity

- Frozen input manifest: `INPUT_MANIFEST.md`
- Promoted evidence index: `qa/feature-evidence/feature-evidence-index.v6.json`
- Database rollback snapshot: `baseline/clip_saas-pre-f48.sql`
- Complete commands: `COMMANDS.md`
- Browser evidence: `T3/browser-monitoring-final.txt`

## Limitations

- No T5 concurrent-user/load/chaos alert or rollback drill was available.
- No T6 production canary or executed production rollback exists.
- Cross-hardware/GPU bitwise reproducibility is not claimed.
- AI incident summarization is intentionally not implemented as an autonomous
  control path; AI cannot promote, pause, recover, or roll back.

## Recommended next slice

The next dependency-complete foundation slice is F36 + F38 (structured AI edit
plan and specialized processing pipeline). F05 remains blocked until those
contracts and evidence pass.
