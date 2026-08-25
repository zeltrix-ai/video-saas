# F58 — Reliable Job Management

- **Domain:** platform
- **Baseline status (2026-08-23):** partial

## Purpose

Make long analysis, generation, render, QA, repair, and publishing work observable, cancellable where safe, retryable, resumable, and idempotent.

## User workflow

Submit request → queued with idempotency key → stage/progress shown → heartbeat/checkpoints → complete, cancel, needs review, or typed failure → safe retry/resume.

## Functional rules

- State transitions are allowlisted and concurrency-safe.
- Every stage declares retry safety, checkpoint data, timeout, attempt limit, and cancellation behavior.
- Worker crashes do not leave permanent false-running jobs.
- Duplicate requests reuse or return the existing operation when appropriate.
- Progress reflects completed work, not invented percentages.

## AI responsibilities

AI is not the job-state authority; it may explain typed status and next actions.

## Deterministic responsibilities

Queue claiming, leases/heartbeats, idempotency, checkpoints, cancellation, retries/backoff, dead-letter/review routing, resource limits, and audit are deterministic.

## Dependencies

- F41

## Acceptance cases

1. Worker interruption leads to safe reclaim/retry.
2. Duplicate generation submission does not duplicate work.
3. Cancellation cannot publish/render after terminal cancellation.
4. UI reconnect shows the authoritative current stage.

## Required tests

T1 state/idempotency/backoff; T2 worker/database fakes; T3 interruption/resume; T5 concurrency/load/chaos.

## Non-goals

Using Colab as a permanent worker.

## Implementation evidence (2026-08-24)

The complete functional contract and required local T0-T3 gates pass under
`qa/runs/20260824-f58-reliable-job-management`. This supports the catalog status
`implemented`. T5 staging concurrency/load/chaos and T6 canary execution remain
unavailable, so this feature is not production-ready.
