# Verification commands

All commands ran from `E:\Clip SAAS` using local XAMPP/MariaDB and the project worker virtual environment.

```powershell
E:\Xamppp\php\php.exe scripts/apply-migrations.php
node tests/web/validate-project-management-slice.mjs
node tests/web/validate-video-context-slice.mjs
node tests/web/validate-confirmed-fixes.mjs
node tests/web/validate-foundation.mjs
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p 'test_*.py' -v
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p 'test_*.py' -v
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m py_compile worker/takeclipps_worker.py
node --check web/public/assets/app.js
.\tests\integration\project-management-slice.ps1
.\tests\integration\video-context-slice.ps1
.\tests\integration\project-management-concurrency.ps1
```

PHP syntax was checked with `E:\Xamppp\php\php.exe -l` across all 35 PHP files under `web`.

Fresh-schema verification streamed `database/schema.sql` and `database/seed.sql` into the disposable database `clip_saas_schema_qa_20260824`, verified table/foreign-key and Phase 7 structures, and then removed only that named disposable database.

Live database verification used `mysql.exe` and `mysqlcheck.exe` against `clip_saas`. Worker exact-child verification ran the normal local worker with `--once --skip-qwen`, and the continuous hidden worker was restored afterward.

Real UI verification used the in-app Browser against `http://127.0.0.1/takeclipps/#projects`; screenshots and the account-switch findings are recorded in `BROWSER_EVIDENCE.md`.
