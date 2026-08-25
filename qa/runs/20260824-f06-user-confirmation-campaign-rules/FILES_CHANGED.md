# F06 bounded change inventory

## Application and database

- `database/migrations/20260824_phase14_campaign_rule_confirmation.sql`
- `database/schema.sql`
- `evals/manifests/f06-rule-confirmation-v1.json`
- `web/src/CampaignRuleConfirmationService.php`
- `web/src/GenerationService.php`
- `web/src/bootstrap.php`
- `web/public/api/campaign-rule-confirmations.php`
- `web/public/index.html`
- `web/public/assets/app.js`
- `web/public/assets/app.css`

## Tests and helpers

- `tests/unit/campaign-rule-confirmation.php`
- `tests/component/campaign-rule-confirmation-database.php`
- `tests/web/validate-f06-rule-confirmation.mjs`
- `tests/integration/f06-fresh-schema.ps1`
- `tests/integration/f06-rule-confirmation-slice.ps1`
- `tests/helpers/confirm_campaign_rule_version.php`
- `tests/helpers/seed_f06_proposal_fixture.php`
- `tests/web/validate-f05-rule-extraction.mjs`
- `tests/unit/test_quality_gates.py`
- `tests/component/test_quality_gate_reports.py`
- `tests/web/validate-f41-quality-gates.mjs`
- `tests/integration/f41-quality-release-gates.ps1`

The F05 static assertion was updated from its former “future F06” wording to
the permanent proposal-versus-confirmed boundary. F41 test defaults now use the
append-only v9 evidence index.

## Canonical product documentation and evidence

- `docs/product/features/F05-ai-campaign-rule-extraction.md`
- `docs/product/features/F06-user-confirmation-campaign-rules.md`
- `docs/product/FEATURE_CATALOG.md`
- `docs/product/IMPLEMENTATION_ROADMAP.md`
- `docs/product/BASELINE_IMPLEMENTATION_AUDIT.md`
- `docs/product/USER_WORKFLOWS.md`
- `docs/product/SYSTEM_ARCHITECTURE.md`
- `docs/product/QA_ACCEPTANCE_MATRIX.md`
- `qa/feature-evidence/feature-evidence-index.v9.json`
- `qa/feature-evidence/feature-evidence-index.v9.sha256`
- `qa/runs/20260824-f06-user-confirmation-campaign-rules/`

There is no Git metadata in this workspace, so rollback is the pre-slice SQL
dump plus this bounded inventory. Unrelated files must be preserved.
