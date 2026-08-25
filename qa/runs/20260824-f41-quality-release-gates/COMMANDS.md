# Commands executed

All commands ran from `E:\Clip SAAS`. Secrets were not written to evidence.

```powershell
# Independent F40 verification
Get-FileHash <every path in qa/runs/20260824-f40-frozen-evaluation/CHECKSUMS.sha256>
.\scripts\validate_product_specs.ps1
node tests/web/validate-f40-evaluation.mjs
.\worker\.venv\Scripts\python.exe -m unittest tests/unit/test_evaluation_system.py -v
.\worker\.venv\Scripts\python.exe -m unittest tests/component/test_f40_evaluation_corpus.py -v
.\tests\integration\f40-evaluation-slice.ps1 -EvidenceRoot E:\Clip SAAS\qa\runs\20260824-f40-reverification

# Rollback capture and F41 red tests
E:\Xamppp\mysql\bin\mysqldump.exe -uroot --single-transaction --routines --triggers --result-file=...\database-pre-slice.sql clip_saas
.\worker\.venv\Scripts\python.exe -m unittest tests/unit/test_quality_gates.py -v
.\worker\.venv\Scripts\python.exe -m unittest tests/component/test_quality_gate_reports.py -v

# T0
.\scripts\validate_product_specs.ps1
node tests/web/validate-f41-quality-gates.mjs
node tests/web/validate-f40-evaluation.mjs
node tests/web/validate-guideline-center-slice.mjs
node tests/web/validate-project-management-slice.mjs
node tests/web/validate-video-context-slice.mjs
node tests/web/validate-confirmed-fixes.mjs
node tests/web/validate-foundation.mjs
node --check web/public/assets/app.js
E:\Xamppp\php\php.exe -l <each of 37 PHP files>
.\worker\.venv\Scripts\python.exe -m py_compile <six affected runtime files>
ConvertFrom-Json <12 F40/F41 JSON files>
[scriptblock]::Create(<three affected PowerShell files>)

# T1/T2
E:\Xamppp\php\php.exe tests/unit/project-settings-test.php
.\worker\.venv\Scripts\python.exe -m unittest discover -s tests/unit -p 'test_*.py' -v
.\worker\.venv\Scripts\python.exe -m unittest discover -s tests/component -p 'test_*.py' -v
E:\Xamppp\mysql\bin\mysqlcheck.exe -uroot clip_saas

# T3 and regressions
.\tests\integration\f41-quality-release-gates.ps1
.\tests\integration\video-context-slice.ps1 -EvidencePath ...\video-context-results.json
.\tests\integration\guideline-center-slice.ps1 -EvidencePath ...\guideline-results.json
.\tests\integration\project-management-slice.ps1 -EvidencePath ...\project-management-results.json
.\tests\integration\project-management-concurrency.ps1 -EvidencePath ...\project-concurrency-results.json
.\worker\.venv\Scripts\python.exe scripts/run_quality_gates.py audit-catalog --registry qa/gates/quality-gate-registry.v1.json --index qa/feature-evidence/feature-evidence-index.v2.json --catalog docs/product/FEATURE_CATALOG.md --output ...\catalog-audit-final.json
.\worker\.venv\Scripts\python.exe scripts/run_quality_gates.py evaluate --registry qa/gates/quality-gate-registry.v1.json --evidence ...\evidence-envelope.json --actor-id local-qa-lead --actor-role qa_lead --output ...\promotion-decision-reverified.json
```
