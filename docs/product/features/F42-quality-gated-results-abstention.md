# F42 — Quality-Gated Results and Abstention

- **Domain:** discovery
- **Baseline status (2026-08-23):** missing

## Purpose

Return fewer or zero clips when evidence, distinctness, compliance, or quality is insufficient instead of manufacturing weak results.

## User workflow

Candidate pool evaluated → hard rejects removed → threshold applied → up to requested count returned → short explanation when fewer/none pass → refine or Find more options.

## Functional rules

- Requested count is a ceiling, not a success condition.
- Fallback behavior cannot bypass grounding, compliance, distinctness, or minimum quality.
- Abstention reason is typed and avoids blaming the user.
- Users may adjust legitimate preferences, but cannot override critical safety/grounding gates.

## AI responsibilities

AI explains why moments did not qualify and suggests narrower/broader discovery directions from available evidence.

## Deterministic responsibilities

Thresholds, hard gates, count, abstention codes, retry options, and analytics are deterministic.

## Dependencies

- F12
- F13
- F14
- F27
- F41
- F52

## Acceptance cases

1. A source with no complete moment returns zero.
2. A five-clip request with two passing moments returns two.
3. No-speech video is not rejected merely for lacking transcript when valid visual evidence exists.
4. Relaxing a preference never relaxes a campaign prohibition.

## Required tests

T1 threshold/count/precedence; T2 no-good fixtures; T3 result messaging; T4 abstention precision and user usefulness.

## Non-goals

Always returning at least one clip.

