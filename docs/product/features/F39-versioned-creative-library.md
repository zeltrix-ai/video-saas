# F39 — Versioned Creative Library

- **Domain:** platform
- **Baseline status (2026-08-23):** missing

## Purpose

Govern all layouts, templates, filters, fonts, effects, caption styles, and creative presets as validated product assets.

## User workflow

Authorized creator/admin registers item → validate assets/schema/compatibility → publish immutable version → users/AI select it → deprecate without breaking history.

## Functional rules

- Each version declares type, assets, parameters, supported aspect ratios/content modes, safe zones, renderer requirements, preview, and status.
- Edits store exact version IDs.
- Deprecated versions remain renderable for history when safe but cannot be newly selected.
- Library and user-accessible UI remain in parity.

## AI responsibilities

AI sees a concise compatible subset with IDs and descriptions; it cannot invent unavailable options.

## Deterministic responsibilities

Manifest validation, storage, compatibility filtering, publication/deprecation, asset checks, entitlement, and version resolution are deterministic.

## Dependencies

- F36
- F41
- F48

## Acceptance cases

1. Published item passes manifest and render fixture checks.
2. An edit re-renders with its original version after a newer version appears.
3. AI request for unknown ID fails safely.
4. Manual catalog equals AI-available approved subset.

## Required tests

T0 manifest/schema/assets; T1 compatibility/version resolution; T2 catalog; T3 reference renders and parity audit.

## Non-goals

Untracked prompt-only templates.

