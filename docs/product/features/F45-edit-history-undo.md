# F45 — Complete Edit History and Undo

- **Domain:** platform
- **Baseline status (2026-08-23):** partial
- **Current verified status (2026-08-24):** implemented at T0-T3; not production-ready

## Purpose

Preserve every meaningful manual, chat, regeneration, and repair change as a reversible version with clear lineage.

## User workflow

Apply action → create immutable new version linked to parent and actor/request → render/QA → browse history → undo/revert/restore creates another version.

## Functional rules

- History records context, instruction/action, plan, affected properties, preserved locks, tool versions, timestamps, and QA references.
- Undo does not delete history; it creates a new state derived from the chosen checkpoint.
- Concurrent edits detect stale parents and require merge/retry.
- Autosaved UI drafts are distinguished from committed edit versions.
- Every manual, chat, regeneration, and repair commit is immutable and records its parent, actor or trusted request source, exact applicable F37 core context, preserved properties/locks, and component lineage.
- Undo and restore are ordinary immutable commits, so an undo can itself be undone.
- Repair versions remain distinguishable from manual and conversational edits.
- Authorization and project/video/clip/version relationships are validated deterministically; model output cannot provide trusted IDs, rewrite history, or bypass concurrency checks.

## AI responsibilities

AI may summarize differences and propose a revert target; it cannot rewrite history.

## Deterministic responsibilities

Version IDs, parent graph, snapshots/deltas, concurrency checks, restoration, authorization, and retention are deterministic.

## Dependencies

- F37 (verified core-context capability under D021; publication context is not required)
- F41
- F58

## Acceptance cases

1. Every committed edit has a parent and actor/source.
2. Undo restores expected state and remains itself undoable.
3. Concurrent stale edit cannot overwrite a newer version silently.
4. Repair versions are identifiable from user edits.
5. Cross-project or cross-video version access is rejected.
6. Existing verified F37 core and F58 reliability regressions remain green.

## Required tests

T1 version graph/concurrency/restore; T2 persistence; T3 multi-step edit/undo; T5 concurrent users.

## Non-goals

Destructive history deletion as ordinary undo.

## Implementation evidence (2026-08-24)

The bounded F45 slice is implemented and evidenced under
`qa/runs/20260824-f45-edit-history-undo/`. Committed manual, conversational,
regeneration, repair, undo, and restore versions are immutable, preserve exact
F37 core context and component lineage, and use optimistic parent checks.
Autosaved drafts use separate storage and never appear as committed versions.
The T0-T3 gates and the F37-core/F58 regression gates pass. T5 concurrent-user
staging and a T6 canary have not run, so this status is not production-ready.
