# Commands executed

All commands ran from `E:\Clip SAAS`.

```powershell
.\evals\fixtures\f40-v1\generate_fixtures.ps1
E:\Xamppp\mysql\bin\mysqldump.exe -uroot --single-transaction --routines --triggers --result-file=E:\Clip SAAS\qa\runs\20260824-f40-frozen-evaluation\database-pre-slice.sql clip_saas
.\scripts\validate_product_specs.ps1
node tests/web/validate-f40-evaluation.mjs
node tests/web/validate-guideline-center-slice.mjs
node tests/web/validate-project-management-slice.mjs
node tests/web/validate-video-context-slice.mjs
node tests/web/validate-confirmed-fixes.mjs
node tests/web/validate-foundation.mjs
node --check web/public/assets/app.js
E:\Xamppp\php\php.exe -l <each PHP file under web>
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m py_compile src/clip_saas/evaluation.py scripts/run_f40_evaluation.py worker/guideline_documents.py worker/takeclipps_worker.py
Get-Content <each F40 JSON file> -Raw | ConvertFrom-Json -Depth 50
[scriptblock]::Create((Get-Content <each F40 PowerShell file> -Raw))
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p 'test_*.py' -v
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p 'test_*.py' -v
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot clip_saas
.\tests\integration\f40-evaluation-slice.ps1
.\tests\integration\video-context-slice.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f40-frozen-evaluation\video-context-results.json
.\tests\integration\guideline-center-slice.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f40-frozen-evaluation\guideline-results.json
.\tests\integration\project-management-slice.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f40-frozen-evaluation\project-management-results.json
.\tests\integration\project-management-concurrency.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f40-frozen-evaluation\project-concurrency-results.json
.\scripts\start-takeclipps.ps1
```
