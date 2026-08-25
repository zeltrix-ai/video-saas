# F26 — Platform-Specific Versions

- **Domain:** editing
- **Baseline status (2026-08-23):** partial

## Purpose

Create linked versions suited to selected platforms without corrupting the master edit.

## User workflow

Choose target platforms → inspect preset differences → generate linked versions → preview/adjust each → approve/export separately.

## Functional rules

- Each platform preset versions aspect ratio, duration constraints, safe zones, caption/CTA behavior, and export settings.
- The master narrative and evidence lineage remain traceable across versions.
- Platform changes create variants, not destructive edits to the approved master.
- Unsupported combinations are rejected with a clear alternative.

## AI responsibilities

AI recommends platform-specific pacing, hook emphasis, and layout from approved rules.

## Deterministic responsibilities

Preset lookup, compatibility, safe zones, duration, variant lineage, render configuration, and file validation are deterministic.

## Dependencies

- F17
- F20
- F21
- F39
- F45

## Acceptance cases

1. 9:16 and another supported preset render from the same master without overwriting it.
2. Each variant records its platform preset version.
3. A platform duration limit triggers trim suggestion or failure, not silent truncation.
4. Approval/export targets the exact variant.

## Required tests

T1 preset/lineage/bounds; T2 renderer compatibility; T3 multi-preset exports; platform-specific visual review.

## Non-goals

Guaranteeing platform algorithm performance.

