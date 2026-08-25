# F37 — Exact Project-Video-Clip Context

- **Domain:** platform
- **Baseline status (2026-08-23):** missing

## Purpose

Guarantee that every analysis, chat, generation, edit, QA, and publication action targets the exact authorized entity the user selected.

## User workflow

User selects project/video/clip → server creates context envelope → every downstream job/action snapshots applicable IDs and versions → UI keeps scope visible.

## Functional rules

- Identity comes from server state and authenticated request, never model inference.
- Relationships are validated at every boundary.
- Switching selection cannot retarget an already submitted plan/job.
- Batch work creates explicit child contexts per video/clip.
- Under D021, core context covers every applicable workspace/account, project, video, clip, guideline/version, chat scope, job/generation request, edit/artifact version, and settings/policy version.
- Publication context is a deferred extension completed with F55 and additionally freezes the platform, destination account, approved Ready artifact and exact clip version, post/schedule identity, calendar time/timezone, publication request/idempotency identity, and cancellation/reschedule context.
- Verified core context may satisfy non-publication feature dependencies without changing this feature's Partial status while the publication extension is outstanding.

## AI responsibilities

AI consumes the envelope and may refer to friendly names; it cannot alter identifiers.

## Deterministic responsibilities

Session/route selection, ownership joins, context envelope, database foreign keys, job payloads, stale-context detection, and audit are deterministic.

## Dependencies

- F58

## Acceptance cases

1. Three-video project isolation passes end to end.
2. A forged video ID outside the workspace is rejected.
3. Switching UI selection during a render does not retarget it.
4. Chat history referencing an old clip cannot edit it after scope changes without explicit reselection.
5. Publication scheduling and mutation target the exact authorized destination, approved artifact/version, schedule/timezone, and idempotent request; this case is deferred to the F55 slice under D021.

## Required tests

T1 relationship/stale-context; T2 authorization; T3 multi-video chat/generation/edit and, with F55, exact publication context; T5 concurrency/security and publishing sandbox behavior.

## Non-goals

Inferring video identity from names like “video 1.”
