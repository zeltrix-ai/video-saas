# Frozen inputs

- F40 manifest: `evals/manifests/f40-multi-niche-v1.json`
- F40 manifest SHA-256:
  `1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`
- F36 fixture: `tests/fixtures/f36/edit-plan-cases.v1.json`
  SHA-256:
  `3CB160186FF0093CC34708A09D162B1DC5CB582E60EFD7BDA3C4D0AC5DA944D6`
- F38 fixture: `tests/fixtures/f38/pipeline-cases.v1.json`
  SHA-256:
  `A3416B99052CD78E43F2D68D31FD1F8C97B6E8AA9D494C9A72902A5FCC5A4190`
- Existing F37/F40/F41/F45/F48/F58, project, guideline, generation, and render
  fixtures are frozen at the hashes recorded by the pre-slice source inventory.
- Test data is synthetic or repository-owned. No customer media is present.

These inputs must not change during the implementation comparison. A fixture
change requires a new run identity and baseline.
