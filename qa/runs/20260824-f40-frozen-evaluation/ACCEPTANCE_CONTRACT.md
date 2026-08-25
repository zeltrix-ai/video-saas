# F40 pre-implementation acceptance contract

## Hypothesis

Given the immutable F40 v1 manifest, the evaluator rejects any hash,
provenance, coverage, split, leakage, or mutation violation; repeated unchanged
runs preserve the exact manifest hash; and a completed champion/challenger
comparison reports overall and per-slice correctness, latency, peak memory,
local cost, failure details, and the authoritative human-review state.

## Frozen inputs

- Manifest: `evals/manifests/f40-multi-niche-v1.json`
- Manifest SHA-256: `1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`
- Schema: `evals/schemas/frozen-evaluation-manifest.v1.schema.json`
- Schema SHA-256: `224E44E5445B27C2DECC9B26814AFE89E5BB3D8C0F648A315CB17C3C319225FE`
- Generator SHA-256: `9CD2FE64AE0FB47423E9483790803C1043FA9C7BDA943DC5BE36758E45209E57`
- Training registry SHA-256: `85EA3019DC99817302E7F2227198708A3AC2C7C0AE79DEC8D8BBA7A87F4F8F10`

The six frozen inputs are repository-owned CC0 synthetic media. No customer,
private, downloaded, or behavioral data is included.

## Baseline

- F40 catalog status: missing.
- Existing `evals/manifests/` contains two hook-specific manifests but no
  executable multi-niche corpus validator, split/leakage guard, technical media
  runner, comparable result schema, slice/resource report, or human-review gate.
- Current database has generic dataset/evaluation tables tied to training runs;
  no F40 filesystem runner or immutable comparison bundle exists.
- Accepted application baseline is F01/F02/F03/F04/F12 implemented, F37/F38/
  F45/F48/F58 partial.

## Acceptance cases

1. An unchanged repeated run verifies and records the identical manifest hash.
2. A champion/challenger comparison includes overall and per-slice correctness,
   latency, peak memory, declared cost, and failure output.
3. A subjective comparison cannot pass without two distinct completed blinded
   human reviews; an objective technical comparison explicitly records that
   human review is not required.
4. Source ID, creator ID, or media-hash leakage between train/validation/test is
   rejected, including a training-registry overlap with test/holdout.
5. Missing provenance, required customer authorization/retention/deletion
   metadata, unsafe paths, missing files, bad hashes, or incomplete required
   coverage fail closed.
6. All six real MP4 fixtures pass ffprobe-based duration, orientation, stream,
   and no-good-label checks and retain case/source/creator/split lineage.

## Gates

- T0: product dependency graph, manifest/schema structure, hashes, safe relative
  paths, provenance, coverage, and compile/static checks pass 100%.
- T1: validators, split/training leakage, frozen-lock, comparison, slice metrics,
  and human-review policy tests pass 100%.
- T2: actual ffprobe adapter validates all six deterministic MP4 fixtures with
  zero schema or lineage failures.
- T3: two complete real-corpus runs plus comparison produce valid immutable
  evidence using the same manifest hash; every case passes.
- Regressions: current F01-F04/F12 required local suites remain green.

F40 may become Implemented only after all local T0-T3 gates pass. This slice
does not claim a model/ranker quality evaluation, T5 staging, T6 canary, or F41.

## Rollback

- Pre-slice database dump: `database-pre-slice.sql`
- SHA-256: `DFC693980EA25F267598558A040118155F7670B38B7F0683D0F3F46228DCB13B`
- Source rollback removes/reverses only the F40 files listed in the final report
  and D020 documentation changes. Preserve post-slice data before any database
  restore; no restore is expected if this filesystem-only implementation fails.
