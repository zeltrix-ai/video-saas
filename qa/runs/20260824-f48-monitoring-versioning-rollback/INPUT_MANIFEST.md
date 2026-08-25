# Frozen F48 inputs

- Run: `20260824-f48-monitoring-versioning-rollback`
- Frozen before F48 implementation changes.
- Deterministic incident fixture: `tests/fixtures/f48/monitoring-cases.v1.json`.
- Context fixtures: existing F37 two-video and project/guideline integration fixtures.
- Edit fixture: `tests/fixtures/f45/edit-history-cases.v1.json`.
- Quality gate registry/index: `qa/gates/quality-gate-registry.v1.json` and `qa/feature-evidence/feature-evidence-index.v4.json` (the immutable pre-implementation baseline). The promoted post-change index is v6.
- Dependency evidence: fresh F41, F45, F58, and F37-core results under this run's `reverification/` directory.
- Database baseline: `baseline/clip_saas-pre-f48.sql`.
- Model/prompt/media inputs are not changed by this slice. No customer content is included.
- Frozen alert threshold: 10-minute window, 4 minimum events, 3 distinct inputs, 50% failure rate.
