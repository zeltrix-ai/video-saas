# Commands executed

All commands ran from `E:\Clip SAAS` in PowerShell 7 unless noted.

## Baseline and migration

```powershell
E:\Xamppp\mysql\bin\mysqldump.exe -uroot --single-transaction --routines --triggers clip_saas > qa/runs/20260824-f48-monitoring-versioning-rollback/baseline/clip_saas-pre-f48.sql
E:\Xamppp\php\php.exe scripts/apply-migrations.php
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot clip_saas
```

## T0

```powershell
Get-ChildItem -Recurse -Filter *.php | ForEach-Object { E:\Xamppp\php\php.exe -l $_.FullName }
Get-ChildItem -Recurse -Filter *.json | ForEach-Object { Get-Content $_.FullName -Raw | ConvertFrom-Json -AsHashtable }
worker\.venv\Scripts\python.exe -m compileall -q src scripts worker tests
Get-ChildItem tests/web -Filter *.mjs | ForEach-Object { node $_.FullName }
worker\.venv\Scripts\python.exe scripts/validate_product_specs.py
E:\Xamppp\php\php.exe scripts/apply-migrations.php
```

## T1 and T2

```powershell
worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p "test_*.py" -v
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
E:\Xamppp\php\php.exe tests/unit/edit-history-test.php
E:\Xamppp\php\php.exe tests/unit/release-monitoring-test.php
worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p "test_*.py" -v
E:\Xamppp\php\php.exe tests/component/edit-history-database.php
E:\Xamppp\php\php.exe tests/component/release-monitoring-database.php
tests/integration/f48-fresh-schema.ps1
```

## T3 and regressions

```powershell
tests/integration/monitoring-release-slice.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/results-final-v2.json
tests/integration/edit-history-slice.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/regressions/f45-results.json
tests/integration/reliable-jobs-slice.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/regressions/f58-results.json
tests/integration/video-context-slice.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/regressions/f37-core-results.json
tests/integration/project-management-slice.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/regressions/project-management-results.json
tests/integration/project-management-concurrency.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/regressions/project-concurrency-results.json
tests/integration/guideline-center-slice.ps1 -EvidencePath qa/runs/20260824-f48-monitoring-versioning-rollback/T3/regressions/guideline-results.json
worker\.venv\Scripts\python.exe -m unittest tests.unit.test_evaluation_system tests.component.test_f40_evaluation_corpus -v
tests/integration/f41-quality-release-gates.ps1 -EvidenceRoot qa/runs/20260824-f48-monitoring-versioning-rollback/T3/f41-v6-final -EvidenceIndex qa/feature-evidence/feature-evidence-index.v6.json
```

## Browser

The authenticated local route `http://127.0.0.1/takeclipps/#monitoring` was
verified in the in-app Chromium browser at desktop and 390x844 mobile viewport.
Pause and recovery were executed through the UI and the resulting pointer and
audit state were inspected.
