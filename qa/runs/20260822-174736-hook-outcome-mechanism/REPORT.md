# Clip SaaS test / experiment run

## Identity

- Run ID: `20260822-174736-hook-outcome-mechanism`
- UTC start: `2026-08-22T17:47:36Z`
- Operator/agent: Codex
- Hypothesis: Replacing the generic topic hook with an evidence-supported outcome-plus-mechanism question will make the clip's value and subject clearer in the first two seconds and will be preferred in paired human review.
- Intended decision: Accept or reject the hook rule challenger after paired review.
- Champion run ID: ad-hoc baseline preserved in this run's `baseline/` folder.
- Challenger description: Change only the persistent title from “AI-BUILT SHOPIFY STORES?” to “THOUSANDS EVERY MONTH WITH AN AI SHOPIFY STORE?”

## Frozen inputs

- Workspace state: not currently a Git repository.
- Evaluation manifest: `manifest.json`, version 1.0.0.
- Label/rubric version: user clarification on 2026-08-22; result + subject/mechanism + attraction, with evidence truthfulness.
- Taxonomy: not changed or consulted by this title-only experiment.
- Prompt/model/ranker: not invoked; unchanged candidate and source window.
- Renderer: deterministic FFmpeg prototype, source window 0.00–12.00 seconds.

## Falsifiable acceptance cases

1. Challenger title contains a viewer-relevant outcome: “thousands every month.”
2. Challenger title contains the mechanism/subject: “AI Shopify store.”
3. The question form avoids presenting the source's opening claim as a guaranteed result.
4. The first 7.28 seconds of speech directly support both the result and mechanism.
5. No “three tools” claim appears because that is unsupported by this selected section.
6. Duration, resolution, codecs, audio rate, source range, captions, reframing, and transition timings remain invariant.
7. Human paired review prefers the challenger for first-two-second clarity, or the challenger is rejected.

## Planned gates

| Gate | Threshold or invariant declared before run | Result | Pass? |
|---|---|---|---|
| Schema/correctness | JSON parses; subtitle file parses | All JSON parsed; FFmpeg parsed ASS | Yes |
| Primary quality metric | Paired human preference for outcome + mechanism clarity | Pending | Pending |
| Critical slices | No unsupported “three tools” or guaranteed-income wording | Question-form hook; no tools claim | Yes |
| Hallucination/evidence | Hook terms supported by transcript within 0–7.28s | Spoken result at 0–3.60s and mechanism at 3.60–7.28s | Yes |
| Render | 12.00s, 1080×1920, H.264/AAC, 48 kHz, 1:1 SAR | Exact invariant verified with ffprobe | Yes |
| Human review | User selects baseline or challenger after seeing both | Pending | Pending |

## Commands executed

Baseline and source hashes were captured with PowerShell `Get-FileHash`. The baseline render and subtitle file were copied into `baseline/` before changing the title. The challenger was rendered with the same FFmpeg source window and filter plan, changing only the ASS title event. FFprobe verified 12.00 seconds, 1080×1920, H.264/AAC, 48 kHz, and square pixels. A representative one-second frame was inspected and the two-line title remained within the mobile safe area.

## Results

- Test tiers: T0 structure/evidence checks and T3 render validation completed.
- Technical result: pass.
- Primary human preference metric: pending.
- Champion render SHA-256: `C9776B3917DE1F601332080936F891A3DBEB385C6B138448FCB307EFD77ED932`.
- Challenger render SHA-256: `F1D696C70D37E6B67E8161F927A3E6B88D38CE8A9A7F7B878F2EF12397E17E7B`.
- Rollback artifacts remain in `baseline/`; challenger artifacts are in `challenger/`.

## Decision

- [ ] Accept challenger
- [ ] Reject challenger
- [x] Investigate; no promotion

Reason: Challenger has not yet completed render validation and paired human review.

Rollback target: `baseline/video1-proof-clip-02-opening-baseline.ass` and `baseline/video1-proof-clip-02-opening-baseline.mp4`.
