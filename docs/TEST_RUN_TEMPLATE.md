# Clip SaaS test / experiment run

Copy this file to `qa/runs/<YYYYMMDD-HHMMSS>-<short-name>/REPORT.md`. Do not edit a previous run to make a new result look better.

## Identity

- Run ID:
- UTC start/end:
- Operator/agent:
- Hypothesis:
- Intended decision:
- Champion run ID:
- Challenger description:

## Frozen inputs

- Git commit / dirty-worktree summary:
- Evaluation manifest path, version, and SHA-256:
- Label/rubric version:
- Taxonomy version/hash:
- Prompt version/hash:
- Output-schema version/hash:
- Model ID and immutable revision:
- Ranker/adapter/checkpoint version:
- Renderer preset/version:

## Environment

- OS / image:
- Python:
- Dependency lock hash:
- GPU / VRAM / driver / CUDA:
- PyTorch / Transformers / bitsandbytes:
- Faster-Whisper / ASR model revision:
- FFmpeg / ffprobe:
- Random seeds and determinism settings:

## Planned gates

| Gate | Threshold or invariant declared before run | Result | Pass? |
|---|---|---|---|
| Schema/correctness | | | |
| Primary quality metric | | | |
| Critical slices | | | |
| Hallucination/evidence | | | |
| Latency | | | |
| Peak memory | | | |
| Cost | | | |
| Human review | | | |
| Security/privacy | | | |

## Commands executed

Record exact commands or notebook execution IDs in order. Do not include secrets.

```text

```

## Results

- Test tier(s):
- Tests passed/failed/skipped:
- Primary metric and uncertainty:
- Champion delta:
- Slice regressions/improvements:
- p50/p95/p99 latency:
- Peak RAM/VRAM:
- Cost per source-video hour:
- Output/schema validation failures:
- Human-review design and result:

## Failures and evidence

For each failure include case ID, stage, expected, actual, suspected cause, artifact path, severity, and whether it became a regression test. Never copy private media or PII into this report.

## Decision

- [ ] Accept challenger
- [ ] Reject challenger
- [ ] Investigate; no promotion

Reason:

Rollback target and procedure:

Follow-up test/issue owners:

## Required artifacts

- `REPORT.md`
- `run.json`
- `environment.json`
- `manifest.json` or immutable reference plus hash
- `metrics.json`
- `failures.jsonl`
- test/JUnit output
- structured logs with secrets/PII removed
- representative predictions/renders permitted for QA
- checksums for generated artifacts
