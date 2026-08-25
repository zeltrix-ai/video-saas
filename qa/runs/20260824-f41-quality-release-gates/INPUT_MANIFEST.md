# Frozen F41 inputs

- F40 manifest: `evals/manifests/f40-multi-niche-v1.json`
- F40 manifest SHA-256:
  `1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`
- Gate registry: `qa/gates/quality-gate-registry.v1.json`, frozen before the
  post-registry T3 execution.
- Current canonical 59-feature catalog and specifications.
- Baseline feature evidence index v1 (to be locked before implementation).
- Deterministic known-pass fixture under `tests/fixtures/f41/`.

The registry thresholds and fixture identities must not be edited after the
post-registry evaluation begins. A future threshold change requires a new
registry version and an append-only decision.
