# F18 — Lock and Regenerate

- **Domain:** discovery
- **Baseline status (2026-08-23):** missing

## Purpose

Allow users to preserve approved properties while regenerating only selected parts of a clip.

## User workflow

Open clip → lock hook/boundaries/captions/layout/music/brand or selected regions → request regeneration → inspect plan → apply → verify locks and result.

## Functional rules

- Explicit “do not change X” creates a request lock even if no persistent lock was toggled.
- Locks identify property, scope, owner, and lifetime.
- A requested action that requires changing a lock blocks or asks for explicit unlock.
- Repair obeys the same locks unless a critical output cannot be made safe; then route to review.

## AI responsibilities

AI proposes changes only to unlocked properties and explains unmet requests caused by locks.

## Deterministic responsibilities

Lock enforcement occurs after plan parsing and before side effects; postconditions compare locked state byte/semantic equality as appropriate.

## Dependencies

- F36
- F45

## Acceptance cases

1. Regenerating layout does not change locked captions/music/boundaries.
2. A conflicting prompt cannot silently unlock.
3. Scoped lock affects only its intended clip/interval.
4. Receipt lists preserved locks.

## Required tests

T1 lock precedence/postconditions; T2 plan validator; T3 chat/manual regeneration; adversarial negation cases.

## Non-goals

Treating a soft preference as a permanent lock.
