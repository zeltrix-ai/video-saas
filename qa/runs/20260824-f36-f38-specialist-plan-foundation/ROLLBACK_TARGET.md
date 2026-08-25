# Rollback target

Pre-slice database image:
`baseline/clip_saas-pre-f36-f38.sql`

SHA-256:
`7DEDA85B68799753B5469678D56608EC3ECF0C37B8DBE8BEDA75F5E154ABE1A8`

Reverse only the phase-12 F36/F38 source, schema, migration, API, worker, UI,
test, and canonical-status changes. Preserve all unrelated user work. Restoring
the SQL image is destructive and is not authorized by this run.

Bounded source rollback inventory:

- `src/clip_saas/edit_plans.py`
- `src/clip_saas/specialist_pipeline.py`
- `src/clip_saas/job_runtime.py`
- `worker/takeclipps_worker.py`
- `web/src/EditPlanService.php`, `web/src/GenerationService.php`, and
  `web/src/bootstrap.php`
- `web/public/api/edit-plans.php`, `web/public/api/pipelines.php`
- `web/public/index.html`, `web/public/assets/app.js`, and
  `web/public/assets/app.css`
- `database/schema.sql` and both `20260824_phase12*` migrations
- the four F36/F38 JSON schemas, F36/F38 fixtures, tests, and evaluation runner
- the F36/F38 canonical status/evidence additions and evidence index v7

Rollback must remove only these phase-12 changes or restore their pre-slice
contents from an independently retained source copy. The workspace has no Git
metadata, so no commit hash is claimed as a source rollback point.
