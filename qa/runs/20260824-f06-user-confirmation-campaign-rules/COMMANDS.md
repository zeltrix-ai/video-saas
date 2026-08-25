# Commands executed

Commands were run from `E:\Clip SAAS` using the repository Python environment,
XAMPP PHP/MySQL, the existing local web server, the pinned Ollama model, and the
in-app browser.

```powershell
node tests/web/validate-f06-rule-confirmation.mjs
E:\Xamppp\php\php.exe tests/unit/campaign-rule-confirmation.php
E:\Xamppp\php\php.exe tests/component/campaign-rule-confirmation-database.php
./tests/integration/f06-fresh-schema.ps1
./tests/integration/f06-rule-confirmation-slice.ps1

worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p test_*.py
worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p test_*.py
E:\Xamppp\php\php.exe tests/unit/<each-php-test>.php
E:\Xamppp\php\php.exe tests/component/<each-php-test>.php
node tests/web/<each-mjs-validator>.mjs

./tests/integration/f05-rule-extraction-slice.ps1
./tests/integration/guideline-center-slice.ps1
./tests/integration/reliable-jobs-slice.ps1
./tests/integration/video-context-slice.ps1
./tests/integration/project-management-slice.ps1
./tests/integration/project-management-concurrency.ps1
./tests/integration/edit-history-slice.ps1
./tests/integration/monitoring-release-slice.ps1
./tests/integration/f36-f38-foundation-slice.ps1
./tests/integration/f41-quality-release-gates.ps1

worker\.venv\Scripts\python.exe scripts/evaluate_f05.py --manifest evals/manifests/f05-rule-extraction-v2.json --output qa/runs/20260824-f06-user-confirmation-campaign-rules/regressions/f05-t4-real-qwen-reverification.json
worker\.venv\Scripts\python.exe scripts/run_quality_gates.py audit-catalog --registry qa/gates/quality-gate-registry.v1.json --index qa/feature-evidence/feature-evidence-index.v9.json --catalog docs/product/FEATURE_CATALOG.md --output qa/runs/20260824-f06-user-confirmation-campaign-rules/T0/catalog-audit.json
```

The in-app browser exercised proposal review and explicit confirmation on the
desktop app, then verified the same state in a same-origin 390x844 browser
frame. Its effective client width was 375 px because of browser chrome/scrollbar.
