# F05 bounded file inventory

## Application and database

- `src/clip_saas/campaign_rules.py`
- `src/clip_saas/job_runtime.py`
- `worker/takeclipps_worker.py`
- `web/src/CampaignRuleService.php`
- `web/src/JobService.php`
- `web/src/bootstrap.php`
- `web/public/api/campaign-rules.php`
- `web/public/index.html`
- `web/public/assets/app.js`
- `web/public/assets/app.css`
- `database/schema.sql`
- `database/migrations/20260824_phase13_campaign_rule_extraction.sql`

## Evaluation and tests

- `scripts/evaluate_f05.py`
- `evals/manifests/f05-rule-extraction-v1.json` and its lock
- `evals/manifests/f05-rule-extraction-v2.json` and its lock
- `evals/fixtures/f05-v1/` deterministic sources and labels
- `evals/rubrics/f05-rule-extraction-human-review-v1.md`
- `tests/unit/test_campaign_rules.py`
- `tests/component/test_campaign_rule_fixtures.py`
- `tests/component/test_campaign_rule_worker.py`
- `tests/integration/f05-fresh-schema.ps1`
- `tests/integration/f05-rule-extraction-slice.ps1`
- `tests/web/validate-f05-rule-extraction.mjs`
- F41 evidence-index default references in the quality-gate tests
- `tests/web/validate-reliable-jobs-slice.mjs`

## Canonical product and evidence

- F05 catalog, feature specification, roadmap, baseline audit, architecture,
  workflow, and QA-matrix status/evidence notes
- `qa/feature-evidence/feature-evidence-index.v8.json` and its lock
- This run directory
- Append-only F36/F38 evidence supersession and `CHECKSUMS.v2.sha256`

No F06/F07 implementation file or confirmed/enforceable-rule store was added.
