# Commands executed

The commands below were run from `E:\Clip SAAS` with the background daemon
stopped so one-shot worker tests could claim deterministically.

## Baseline and migration

```powershell
E:\Xamppp\mysql\bin\mysqldump.exe --host=127.0.0.1 --user=root --single-transaction --routines --triggers --result-file=...\baseline\clip_saas-pre-f58.sql clip_saas
E:\Xamppp\php\php.exe scripts/apply-migrations.php
```

## T0

```powershell
pwsh -NoProfile -File scripts/validate_product_specs.ps1
node tests/web/validate-confirmed-fixes.mjs
node tests/web/validate-f40-evaluation.mjs
node tests/web/validate-f41-quality-gates.mjs
node tests/web/validate-foundation.mjs
node tests/web/validate-guideline-center-slice.mjs
node tests/web/validate-project-management-slice.mjs
node tests/web/validate-reliable-jobs-slice.mjs
node tests/web/validate-video-context-slice.mjs
node --check web/public/assets/app.js
E:\Xamppp\php\php.exe -l <each PHP file under web and scripts>
worker\.venv\Scripts\python.exe -m compileall -q src worker tests
# JSON parse and PowerShell AST parse loops recorded in T0/static-results-final.txt
```

## T1 and T2

```powershell
worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p 'test_*.py' -v
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p 'test_*.py' -v
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot --check clip_saas
# A temporary clip_saas_f58_schema_test database imported schema.sql + seed.sql,
# asserted 102 tables/24 policies/2 new statuses, then was explicitly removed.
```

## T3

```powershell
pwsh -NoProfile -File tests/integration/reliable-jobs-slice.ps1 -EvidencePath ...\T3\reliable-jobs-results-final.json
pwsh -NoProfile -File tests/integration/video-context-slice.ps1 -EvidencePath ...\regressions\video-context-results-final.json
pwsh -NoProfile -File tests/integration/guideline-center-slice.ps1 -EvidencePath ...\regressions\guideline-results-final.json
pwsh -NoProfile -File tests/integration/project-management-slice.ps1 -EvidencePath ...\regressions\project-management-results.json
pwsh -NoProfile -File tests/integration/project-management-concurrency.ps1 -EvidencePath ...\regressions\project-concurrency-results.json
pwsh -NoProfile -File tests/integration/f40-evaluation-slice.ps1 -EvidenceRoot ...\regressions\f40
pwsh -NoProfile -File tests/integration/f41-quality-release-gates.ps1 -EvidenceRoot ...\regressions\f41 -EvidenceIndex qa\feature-evidence\feature-evidence-index.v3.json
```

The first red unit/static executions and superseded integration attempts are
described in `REPORT.md`; no failing result was silently discarded.
