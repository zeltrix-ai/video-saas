# Bounded file inventory

## Application and worker

- `src/clip_saas/edit_plans.py`
- `src/clip_saas/specialist_pipeline.py`
- `src/clip_saas/job_runtime.py`
- `worker/takeclipps_worker.py`
- `web/src/EditPlanService.php`
- `web/src/GenerationService.php`
- `web/src/bootstrap.php`
- `web/public/api/edit-plans.php`
- `web/public/api/pipelines.php`
- `web/public/index.html`
- `web/public/assets/app.js`
- `web/public/assets/app.css`

## Database

- `database/migrations/20260824_phase12_edit_plans_specialist_pipeline.sql`
- `database/migrations/20260824_phase12_1_edit_plan_base_state.sql`
- `database/schema.sql`

## Schemas, fixtures, evaluation, and tests

- `evals/schemas/edit-plan-proposal.v1.schema.json`
- `evals/schemas/edit-plan.v1.schema.json`
- `evals/schemas/specialist-stage-contract.v1.schema.json`
- `evals/schemas/specialist-stage-output.v1.schema.json`
- `tests/fixtures/f36/edit-plan-cases.v1.json`
- `tests/fixtures/f38/pipeline-cases.v1.json`
- `tests/unit/test_edit_plans.py`
- `tests/unit/test_specialist_pipeline.py`
- `tests/unit/edit-plan-test.php`
- `tests/component/test_specialist_pipeline_component.py`
- `tests/component/edit-plan-pipeline-database.php`
- `tests/integration/f36-f38-fresh-schema.ps1`
- `tests/integration/f36-f38-foundation-slice.ps1`
- `tests/integration/f36-f38-evaluation.ps1`
- `tests/web/validate-f36-f38-foundation.mjs`
- `scripts/run_f36_f38_evaluation.py`
- regression default updates in the F41 evidence-index tests and F58 static
  job-type assertion

## Canonical documentation and evidence

- `docs/product/FEATURE_CATALOG.md`
- `docs/product/IMPLEMENTATION_ROADMAP.md`
- `docs/product/BASELINE_IMPLEMENTATION_AUDIT.md`
- `docs/product/SYSTEM_ARCHITECTURE.md`
- `docs/product/USER_WORKFLOWS.md`
- `docs/product/QA_ACCEPTANCE_MATRIX.md`
- `docs/product/features/F36-structured-ai-edit-plan-engine.md`
- `docs/product/features/F38-specialized-processing-pipeline.md`
- `qa/feature-evidence/feature-evidence-index.v7.json` and hash lock
- this run directory

No feature ID, dependency edge, exclusion, or unrelated feature status was
changed. The feature manifest retains historical baseline statuses by design.
