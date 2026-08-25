# Verification commands

All commands ran from `E:\Clip SAAS`.

```powershell
node tests/web/validate-video-context-slice.mjs
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -v
E:\Clip SAAS\worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -v
node tests/web/validate-confirmed-fixes.mjs
node tests/web/validate-foundation.mjs
E:\Xamppp\php\php.exe scripts/apply-migrations.php
.\tests\integration\video-context-slice.ps1
```

PHP syntax validation ran `E:\Xamppp\php\php.exe -l` across all 31 PHP files under `web`. JavaScript syntax used `node --check web/public/assets/app.js`; Python syntax used `python -m py_compile worker/takeclipps_worker.py`.

Database verification used the local XAMPP `mysql.exe`/`mysqlcheck.exe` against `clip_saas`, including composite-context orphan queries and range-constraint queries. Fresh-schema evidence was generated in disposable database `clip_saas_schema_qa_20260823`, then that database was removed.

The existing 72-case API audit was rerun after the server changes; its complete console is `t3-full-api-audit-final.txt`.
