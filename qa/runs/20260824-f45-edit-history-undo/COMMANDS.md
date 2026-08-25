# Commands executed

Representative commands were executed from `E:\Clip SAAS` with XAMPP MariaDB
and Apache already available locally.

```powershell
# Dependency and documentation checks
node tests/web/validate-d021-context-dependencies.mjs
pwsh -NoProfile -File scripts/validate_product_specs.ps1

# Migration and database checks
E:\Xamppp\php\php.exe scripts/apply-migrations.php
E:\Xamppp\mysql\bin\mysqlcheck.exe -h 127.0.0.1 -P 3306 -u root clip_saas
E:\Xamppp\mysql\bin\mysql.exe -h 127.0.0.1 -P 3306 -u root < temporary-fresh-schema-input.sql

# Smallest tests first
E:\Xamppp\php\php.exe tests/unit/edit-history-test.php
E:\Xamppp\php\php.exe tests/component/edit-history-database.php
node tests/web/validate-edit-history-slice.mjs

# Full T0-T2
Get-ChildItem -Recurse -Filter *.php | ForEach-Object { E:\Xamppp\php\php.exe -l $_.FullName }
Get-ChildItem -Recurse -Filter *.json | ForEach-Object { Get-Content -Raw $_.FullName | ConvertFrom-Json }
worker\.venv\Scripts\python.exe -m compileall worker scripts tests
worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p "test_*.py" -v
worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p "test_*.py" -v
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php

# T3 and regressions
pwsh -NoProfile -File tests/integration/edit-history-slice.ps1 -EvidencePath qa/runs/20260824-f45-edit-history-undo/T3/results-final.json
pwsh -NoProfile -File tests/integration/reliable-jobs-slice.ps1 -EvidencePath qa/runs/20260824-f45-edit-history-undo/regressions/f58-results.json
pwsh -NoProfile -File tests/integration/video-context-slice.ps1 -EvidencePath qa/runs/20260824-f45-edit-history-undo/regressions/f37-core-results.json
pwsh -NoProfile -File tests/integration/guideline-center-slice.ps1 -EvidencePath qa/runs/20260824-f45-edit-history-undo/regressions/guideline-results.json
pwsh -NoProfile -File tests/integration/project-management-slice.ps1 -EvidencePath qa/runs/20260824-f45-edit-history-undo/regressions/project-results.json
pwsh -NoProfile -File tests/integration/project-management-concurrency.ps1 -EvidencePath qa/runs/20260824-f45-edit-history-undo/regressions/project-concurrency-results.json
pwsh -NoProfile -File tests/integration/f41-quality-release-gates.ps1 -EvidenceRoot qa/runs/20260824-f45-edit-history-undo/reverification/f41 -EvidenceIndex qa/feature-evidence/feature-evidence-index.v4.json

# Promotion/catalog evidence
worker\.venv\Scripts\python.exe scripts/run_quality_gates.py audit-catalog --registry qa/gates/quality-gate-registry.v1.json --index qa/feature-evidence/feature-evidence-index.v4.json --catalog docs/product/FEATURE_CATALOG.md --output qa/runs/20260824-f45-edit-history-undo/T0/catalog-audit-final.json
```

The browser-control run navigated the local project/video/candidate/editor flow,
opened the History tab, inspected visible version identity, and checked browser
console errors. Its evidence is `T3/browser-ui-final.txt`.
