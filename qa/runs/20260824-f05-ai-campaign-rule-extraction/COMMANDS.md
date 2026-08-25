# Commands executed

The relevant commands were executed from `E:\Clip SAAS` with the repository
Python virtual environment, XAMPP PHP/MySQL, local Ollama, and FFmpeg tools.

```powershell
node tests/web/validate-f05-rule-extraction.mjs
worker\.venv\Scripts\python.exe -m unittest tests.unit.test_campaign_rules
worker\.venv\Scripts\python.exe -m unittest tests.component.test_campaign_rule_fixtures tests.component.test_campaign_rule_worker
./tests/integration/f05-fresh-schema.ps1
./tests/integration/f05-rule-extraction-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
worker\.venv\Scripts\python.exe scripts/evaluate_f05.py --manifest evals/manifests/f05-rule-extraction-v1.json --output qa/runs/20260824-f05-ai-campaign-rule-extraction/T4/results.json
worker\.venv\Scripts\python.exe scripts/evaluate_f05.py --manifest evals/manifests/f05-rule-extraction-v2.json --output qa/runs/20260824-f05-ai-campaign-rule-extraction/T4/results-v2.json
worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p test_*.py
worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p test_*.py
E:\Xamppp\php\php.exe tests/unit/<each-php-test>.php
E:\Xamppp\php\php.exe tests/component/<each-php-test>.php
node tests/web/<each-mjs-validator>.mjs
./tests/integration/guideline-center-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/reliable-jobs-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/video-context-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/project-management-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/project-management-concurrency.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/edit-history-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/monitoring-release-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
./tests/integration/f36-f38-foundation-slice.ps1 -BaseUrl http://127.0.0.1:4173/api
worker\.venv\Scripts\python.exe scripts/run_quality_gates.py audit-catalog --registry qa/gates/quality-gate-registry.v1.json --index qa/feature-evidence/feature-evidence-index.v8.json --catalog docs/product/FEATURE_CATALOG.md --output qa/runs/20260824-f05-ai-campaign-rule-extraction/T0/catalog-audit.json
```

The browser workflow was verified in the in-app browser at desktop and
390x844 mobile viewports. Exact DOM, overflow, touch-target, and console results
are in `browser/verification.json`.
