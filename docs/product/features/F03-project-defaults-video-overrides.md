# F03 — Project Defaults and Video Overrides

- **Domain:** project
- **Baseline status (2026-08-23):** missing

## Purpose

Provide reusable project settings while allowing intentional exceptions for an individual video.

## User workflow

Set project defaults → select video → inherit values or override selected fields → reset an override to inherit again.

## Functional rules

- Every overridable value records scope and effective source.
- Changing a project default affects inheriting videos only and does not rewrite explicit overrides.
- A generation snapshot stores resolved values so later default changes do not mutate past work.
- UI visibly labels Inherited and Overridden values.

## AI responsibilities

AI may recommend defaults from confirmed campaign rules but cannot activate them without the appropriate user action.

## Deterministic responsibilities

A resolver produces a typed effective-settings snapshot from project defaults plus video overrides.

## Dependencies

- F02
- F37
- F39

## Acceptance cases

1. Two videos inherit the same default; one override remains unchanged after the project default changes.
2. Resetting the override immediately resolves to the current project value.
3. Past generation runs retain their original resolved snapshot.

## Required tests

T1 inheritance/precedence/version tests; T2 persistence; T3 UI state and generation snapshot.

## Non-goals

Unversioned global preferences silently overriding campaign or video settings.
