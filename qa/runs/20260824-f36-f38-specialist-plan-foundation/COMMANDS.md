# Commands executed

Representative exact promotion commands (all from `E:\Clip SAAS`):

```powershell
node tests/web/validate-f36-f38-foundation.mjs
node tests/web/validate-d021-context-dependencies.mjs
node tests/web/validate-f40-evaluation.mjs
node tests/web/validate-f41-quality-gates.mjs
pwsh -NoProfile -File scripts/validate_product_specs.ps1
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m py_compile src/clip_saas/edit_plans.py src/clip_saas/specialist_pipeline.py src/clip_saas/job_runtime.py worker/takeclipps_worker.py
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -v
E:\Xamppp\php\php.exe tests/unit/edit-plan-test.php
E:\Xamppp\php\php.exe tests/unit/edit-history-test.php
E:\Xamppp\php\php.exe tests/unit/release-monitoring-test.php
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -v
E:\Xamppp\php\php.exe tests/component/edit-plan-pipeline-database.php
E:\Xamppp\php\php.exe tests/component/edit-history-database.php
E:\Xamppp\php\php.exe tests/component/release-monitoring-database.php
pwsh -NoProfile -File tests/integration/f36-f38-fresh-schema.ps1
pwsh -NoProfile -File tests/integration/f36-f38-foundation-slice.ps1
pwsh -NoProfile -File tests/integration/f36-f38-evaluation.ps1
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot clip_saas
```

The final T0 harness additionally executes every `tests/web/*.mjs` validator.
Regression commands executed in this run include the existing video-context,
project-management/concurrency, guideline-center, F40, F41, F45, F48, and F58
integration suites. Complete stdout is retained in the tier and regression
directories.
