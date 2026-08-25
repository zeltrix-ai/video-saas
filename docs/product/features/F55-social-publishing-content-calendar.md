# F55 — Social Publishing and Content Calendar

- **Domain:** distribution
- **Baseline status (2026-08-23):** partial

## Purpose

Schedule or publish approved Ready clips to explicitly connected social destinations from a calendar.

## User workflow

Connect supported account → open calendar → choose approved clip/variant → edit copy/thumbnail/time → confirm → schedule/publish → track state/cancel/reschedule.

## Functional rules

- Each connector declares platform, account, capabilities, limits, token state, and supported post types.
- Only exact approved Ready artifacts can be scheduled.
- Idempotency prevents duplicate posts; cancellation/reschedule follows platform capability.
- Time zones and daylight changes are explicit.
- Failed authentication or rate limits produce recoverable states.
- This slice consumes verified F37 core context and completes the deferred F37 publication extension by freezing the exact platform, authorized destination account, approved Ready artifact and clip version, post/schedule identity, calendar time/timezone, publication request/idempotency identity, and cancellation/reschedule context.

## AI responsibilities

AI proposes editable post copy, hashtags, thumbnail text, and timing from clip/campaign context.

## Deterministic responsibilities

OAuth/token handling, permissions, artifact freezing, calendars, time conversion, validation, idempotency, retries, platform calls, and audit are deterministic.

## Dependencies

- F37 (verified core-context capability; F55 completes its publication extension under D021)
- F26
- F27
- F30
- F49
- F54
- F58

## Acceptance cases

1. Scheduled post preserves the chosen artifact even if a new edit appears.
2. Duplicate request does not double-post.
3. Disconnected account pauses/fails visibly without losing schedule intent.
4. User can cancel or reschedule when platform permits.
5. Every publish, schedule, cancel, and reschedule action preserves the exact authorized F37 publication context and rejects stale or mismatched context.

## Required tests

T1 calendar/time/idempotency/state; T2 connector fakes; T3 calendar UI; T5 sandbox platform, rate-limit, and auth-expiry tests.

## Non-goals

Importing source videos from third-party services.
