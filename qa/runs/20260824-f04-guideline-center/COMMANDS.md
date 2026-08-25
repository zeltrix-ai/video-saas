# Commands executed

All commands ran from `E:\Clip SAAS` against local XAMPP/MariaDB and the project worker environment.

```powershell
E:\Xamppp\php\php.exe scripts/apply-migrations.php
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
.\tests\integration\guideline-center-slice.ps1
.\tests\integration\project-management-slice.ps1
.\tests\integration\video-context-slice.ps1
.\tests\integration\project-management-concurrency.ps1
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot clip_saas
```

The always-on Python worker must be paused while
`guideline-center-slice.ps1` runs. The suite starts an isolated one-shot
worker for each queued document so it can assert the expected success or
failure result deterministically; another worker consuming the same job can
make that harness assertion fail even when the authoritative job and version
state are correct. Restart the normal worker after the suite completes.

Fresh-schema verification replaced only the hard-coded database name in the in-memory `schema.sql` and `seed.sql` streams, imported them into the exact disposable database `clip_saas_schema_qa_20260824_f04`, verified counts and F04 columns, then dropped only that named disposable database.

Real UI verification used the in-app Browser at `http://127.0.0.1/takeclipps/#projects` with 390x844 and desktop viewports. The browser submitted non-sensitive synthetic QA guideline text to the local app, the normal worker processed its exact job, and the UI selected the resulting current source.
