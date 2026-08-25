# F23 — B-Roll and Supporting Media

- **Domain:** editing
- **Baseline status (2026-08-23):** missing

## Purpose

Let users add, replace, time, and remove supporting media while preserving source meaning and speech visibility.

## User workflow

Select interval or request via chat → inspect suggested approved assets/frames → choose placement and fit → preview → apply and QA.

## Functional rules

- Every asset must be available to the workspace and compatible with the renderer.
- AI suggestions include why the asset supports the spoken idea and avoid misleading literalization.
- B-roll never hides mandatory on-screen evidence or speaker reactions without user intent.
- Manual and chat access expose the same placement options.

## AI responsibilities

AI searches the approved project/creative media pool and proposes semantically relevant intervals and treatments.

## Deterministic responsibilities

Authorization, asset IDs, interval bounds, fit/crop, transitions, layer ordering, audio behavior, versioning, and rendering are deterministic.

## Dependencies

- F08
- F18
- F35
- F39
- F45

## Acceptance cases

1. Inserted media appears only in the chosen interval.
2. Removing/replacing it creates a reversible version.
3. Unauthorized or missing assets are rejected before render.
4. B-roll suggestion can be declined without other changes.

## Required tests

T1 interval/layer compatibility; T2 media authorization; T3 insert/replace/render; T4 relevance and misleading-context review.

## Non-goals

A cross-project stock-search product or unrestricted web asset retrieval.

