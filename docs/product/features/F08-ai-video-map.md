# F08 — AI Video Map

- **Domain:** understanding
- **Baseline status (2026-08-23):** partial

## Purpose

Explain what the selected video contains before clip instructions: summary, chapters/events, speakers, visuals, audio, screenshares, text, and timestamps.

## User workflow

Analysis completes → Video Map opens → user browses summary and timestamped events → clicks an event to seek playback or start discovery.

## Functional rules

- Map facts link to source intervals and analysis versions.
- Distinguish detected fact, model interpretation, and low-confidence inference.
- Cache by source checksum plus analysis configuration.
- Partial analysis states are visible; missing modalities are not fabricated.

## AI responsibilities

Qwen synthesizes grounded summaries and event labels from specialist outputs.

## Deterministic responsibilities

Specialist analyzers create timestamped evidence; the server versions, caches, bounds-checks, and serves the map.

## Dependencies

- F37
- F38

## Acceptance cases

1. Clicking a map event seeks the correct interval.
2. Reopening an unchanged video reuses the map.
3. Changing an analysis-critical version creates a new map.
4. A silent video produces visual/audio facts without invented speech.

## Required tests

T1 cache/version/bounds; T2 synthetic scene/audio fixtures; T3 map-to-player; T4 grounding and usefulness by niche.

## Non-goals

Cross-project search.
