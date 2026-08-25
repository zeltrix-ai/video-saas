# Result-first hook video experiment

## Identity

- Run ID: `20260822-182520-result-first-hook-video`
- UTC start: `2026-08-22T18:25:20Z`
- Operator/agent: Codex
- Hypothesis: Reordering the existing payoff material so verified profit appears in the first seconds, followed immediately by full cost context and scaling meaning, will improve hook clarity without creating a misleading $1-total-cost claim.
- Intended decision: Paired human comparison against the existing chronological payoff clip.
- Champion: `video1-proof-clip-03-payoff.mp4`, preserved in `baseline/`.
- Challenger: Result-first 27.10-second edit with evidence-aligned hook and controlled transitions.

## Frozen inputs

- Manifest: `evals/manifests/video1_result_first_hook_v1.json`
- Source and transcript hashes are recorded in the manifest.
- Hook reasoning knowledge base: v1.
- Renderer: deterministic FFmpeg prototype.

## Acceptance cases declared before implementation

1. The first 4.60 seconds state and show the verified $80.35 profit.
2. The hook says `$1 Shopify setup`, not `$1 total investment`.
3. The clip explicitly preserves the $50 marketing cost and approximately $90.50 total cost.
4. Reordered speech remains semantically coherent: result → real math → why it matters.
5. No new spoken claim, quote, result, or event is invented.
6. Output is 27.10 seconds, 1080×1920, square pixels, H.264/AAC, and 48 kHz audio.
7. Captions remain inside the vertical safe area and the original cost graphic stays readable.
8. Transitions indicate the two narrative jumps without distracting from evidence.
9. Human paired review decides whether the challenger is clearer and more engaging than the champion.

## Planned gates

| Gate | Threshold or invariant | Result | Pass? |
|---|---|---|---|
| Evidence | Hook/result/costs supported by source timestamps | Profit, setup, marketing, and total cost preserved | Yes |
| Narrative | Result → costs → meaning is understandable | Three-part reordered structure manually inspected | Yes |
| Render | 27.10s, 1080×1920, H.264/AAC, 48 kHz, 1:1 SAR | 27.12s; all other invariants exact | No (strict duration); one-frame-grid tolerance acceptable |
| Visual QA | Titles, captions, presenter, and cost graphics are legible | Five representative frames passed | Yes |
| Human review | User compares champion and challenger | Pending | Pending |

## Results

- Hook reasoning: Result First supported by Specificity and Context/Clipping.
- First 4.60 seconds contain the spoken and visible $80.35 profit.
- The cost section explicitly retains $50 marketing, the $1 Shopify fee, and approximately $90.50 total cost.
- The final section explains the $1 setup wording and ends on the scaling implication.
- Transitions are limited to the two narrative jumps plus the final scaling accent.
- Full render decodes successfully and five representative frames pass visual inspection.
- The output is 27.12 seconds because a 27.10-second target is not frame-aligned at 25 fps. This low-severity specification mismatch is recorded in `failures.jsonl` rather than silently changing the declared gate.
- Challenger SHA-256: `A55375384EF0F8E04C555EB882CD0ADFA28F363FC88620C6ACE67810FE2890C5`.
- Mobile preview SHA-256: `8A663E7096B8A7E8A948F55EF2ED6BC8D634A38D3A8A3831D90767DCD09BF7A0`.

## Decision

- [ ] Accept challenger
- [ ] Reject challenger
- [x] Investigate; no promotion

Reason: Challenger has not yet been rendered, validated, and reviewed.
