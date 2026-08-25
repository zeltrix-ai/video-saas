# F12 — Per-Video Clip Quantity

- **Domain:** project
- **Baseline status (2026-08-23):** partial

## Purpose

Let users choose the maximum number of clips independently for each selected video while communicating the quality tradeoff.

## User workflow

Select video → choose 1, Up to 3 (recommended/default), Up to 5, or AI decides → see quality notice → generate.

## Functional rules

- MVP default is Up to 3 and hard maximum is 5.
- The selected value is stored at video scope or as a generation snapshot, not inferred from project order.
- Count is a ceiling; quality gates may return fewer.
- Increasing count displays a concise warning that weaker distinct moments may not exist.

## AI responsibilities

AI decides final returned count only from passing candidates and may explain why fewer were returned.

## Deterministic responsibilities

API validates allowed values, persists scope, snapshots the request, and enforces the maximum independently for concurrent videos.

## Dependencies

- F02
- F03

## Acceptance cases

1. Two videos in one project can request different counts.
2. No request or API manipulation exceeds five.
3. Default is three on a new video.
4. A two-qualifying-moment source returns two for a request of five.

## Required tests

T1 validation/inheritance; T2 API scope; T3 multi-video UI and abstention.

## Non-goals

Promising exactly the selected count.
