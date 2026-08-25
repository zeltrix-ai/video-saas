# Frozen F45 evaluation inputs

- Feature contract: `docs/product/features/F45-edit-history-undo.md` after the
  approved D021 clarification and before implementation code.
- Context contract: `docs/product/features/F37-exact-project-video-clip-context.md`.
- Job contract: `docs/product/features/F58-reliable-job-management.md`.
- Deterministic state fixture: `tests/fixtures/f45/edit-history-cases.v1.json`.
- Media fixture A: `qa/runs/20260823-structure-phase3/artifacts/scene-silence.mp4`.
- Media fixture B: `qa/runs/2026-08-23-full-site-test/fixtures/upload-test.mp4`.
- F41 registry: `qa/gates/quality-gate-registry.v1.json`.
- F41 evidence index baseline: `qa/feature-evidence/feature-evidence-index.v3.json`.
- Database rollback image: `baseline/clip_saas-pre-f45.sql`.

These fixtures are frozen for the slice. Confirmed failures may add regression
fixtures, but the declared pass/fail cases and original inputs are not edited to
make an implementation pass.
