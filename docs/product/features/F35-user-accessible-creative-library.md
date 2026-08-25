# F35 — User-Accessible Creative Library

- **Domain:** editing
- **Baseline status (2026-08-23):** missing

## Purpose

Expose every approved layout, template, filter, and related creative option available to AI through both manual controls and chat.

## User workflow

Open creative library → browse/filter/preview approved options → apply/edit/remove/restore manually or request the same by chat.

## Functional rules

- No AI-only hidden creative option.
- Availability, compatibility, plan entitlement if any, and deprecation are visible.
- User can inspect what a template changes before applying.
- Remove and restore operate through edit versions, not destructive mutation.

## AI responsibilities

AI recommends and selects only valid IDs from the current context's approved library version.

## Deterministic responsibilities

Catalog queries, compatibility, previews, asset authorization, application, removal, versioning, and manual/chat parity are deterministic.

## Dependencies

- F39
- F45

## Acceptance cases

1. Every AI-selectable layout/template/filter appears in the manual library.
2. Applying the same option manually or by chat produces equivalent plan state.
3. Deprecated/unavailable items cannot be newly applied.
4. Removing an option restores a valid prior/base state.

## Required tests

T0 manifest parity; T1 compatibility/equivalence; T2 catalog API; T3 browse/apply/chat/remove/restore.

## Non-goals

Pretending that the foundation model itself owns templates.

