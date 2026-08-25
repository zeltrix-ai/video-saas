# Commands executed

All commands ran from `E:\Clip SAAS` against local XAMPP/MariaDB and the
project worker environment.

```powershell
node tests/web/validate-guideline-center-slice.mjs
node tests/web/validate-project-management-slice.mjs
node tests/web/validate-video-context-slice.mjs
node tests/web/validate-confirmed-fixes.mjs
node tests/web/validate-foundation.mjs
node --check web/public/assets/app.js
E:\Xamppp\php\php.exe -l <each PHP file under web>
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p 'test_*.py' -v
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p 'test_*.py' -v
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m py_compile worker/guideline_documents.py worker/takeclipps_worker.py
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot clip_saas
.\tests\integration\guideline-center-slice.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f04-reverification\t3-api-results-clean.json
.\tests\integration\project-management-slice.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f04-reverification\project-management-results.json
.\tests\integration\video-context-slice.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f04-reverification\video-context-results-clean.json
.\tests\integration\project-management-concurrency.ps1 -EvidencePath E:\Clip SAAS\qa\runs\20260824-f04-reverification\project-concurrency-results.json
.\scripts\validate_product_specs.ps1
```
