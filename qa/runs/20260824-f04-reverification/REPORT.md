# F04 independent re-verification

## Outcome

Current source still satisfies the accepted F04 T0-T3 contract. The frozen
fixture manifest was not changed.

- T0 static: 20/20 passed.
- T1 guideline document units: 5/5 passed.
- T2 deterministic parser fixtures: 4/4 passed.
- T3 guideline upload/extraction/version workflow: 28/28 passed with the
  always-on worker paused, then restored as PID 20544.
- T0 regressions: project management 22/22, exact-video context 26/26,
  confirmed fixes 11/11, foundation/PWA 17/17, JavaScript 1/1, PHP lint
  37/37, Python compile 2/2, and product-spec package 6/6 passed.
- T1 regressions: project-settings PHP 6/6 and Python unit 29/29 passed.
- T2 regressions: Python component 8/8 and all 99 live MariaDB tables passed
  `mysqlcheck`.
- T3 regressions: project management 25/25, exact-video 27/27, and local
  project concurrency/races 5/5 passed.

## Preserved failure evidence

The first T3 invocation ran while the always-on worker was active. That worker
correctly consumed several queued jobs before the harness's one-shot worker,
so six harness-local worker-result assertions failed even though the saved
authoritative job/version state had completed. The 22/28 result is preserved
in `t3-api-results.json`; the isolated 28/28 result is preserved in
`t3-api-results-clean.json`. The accepted run's command documentation now
records this isolation precondition.

The first exact-video regression invocation was interrupted before its
eight-minute deadline because project-management batch children were still in
the shared local queue. The normal worker drained those synthetic QA jobs; the
suite was then rerun against an empty queue and passed 27/27. No failed result
file was produced by the interrupted invocation.

## Confirmed documentation-gate repair

`scripts/validate_product_specs.ps1` incorrectly required the catalog's
current status to equal each manifest/spec's immutable 2026-08-23 baseline
status. Its failing output identified F01, F02, F03, F04, F12, and F37. The
validator now checks immutable baseline status only between manifest and
individual specification, while independently validating catalog
identity/link/domain/phase and the allowed current-status vocabulary. The
corrected validator passes all six package checks.

## Frozen input and rollback

- Manifest: `tests/fixtures/guidelines/manifest.json`
- SHA-256: `3EC4963BCA0C81B5149CF4020682276DF9A3CF099BFBFEB217670D2E5451F99B`
- Rollback target: `qa/runs/20260824-f04-guideline-center/database-pre-slice.sql`
- No schema or runtime behavior changed during re-verification.
