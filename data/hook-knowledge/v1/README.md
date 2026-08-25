# Hook knowledge base v1

This knowledge base converts the user-supplied 2026 hook packs into reasoning artifacts for ClipRank. It does **not** treat any raw hook, tier, platform assignment, or family count as proof of performance.

## What the audit found

- The large CSV and JSONL contain exactly 200,000 matching ordered records with zero parity mismatches.
- Coverage matches the pack guide: 25 categories, 237 niches, 25 hook families, and three platforms.
- Only 110,655 normalized hook sentences are unique; 89,345 rows are exact duplicates.
- Only 22,003 conditioned surface structures were detected, producing an 88.9985% surface-template reuse ratio.
- The top 30 structures cover 15.8365% of all rows.
- At least 1,859 rows have a likely grammar-risk pattern such as singular “was” before a plural moment signal.
- Every one of the 237 niches contains all 25 hook families, and each niche is assigned to exactly one platform. That strongly indicates generated allocation, not measured niche/platform preference.
- The 2,400-row file has 24 pattern labels and 10 suggested niches. Its Tier A/B values have no supplied outcome evidence.

## What ClipRank should learn from it

- Niche vocabulary, source types, clip styles, moment signals, and suggested multimodal detectors.
- The underlying logic of 25 hook families.
- Evidence requirements and failure modes for each family.
- Which reasoning families are plausible for a niche and moment type.

## What ClipRank must not learn from it

- That a repeated sentence is a winning hook.
- That replacing a moment or niche noun creates an original, suitable hook.
- That `platform_fit`, `Strength_Tier`, or corpus frequency is experimentally validated.
- That a result, quote, reaction, reveal, number, or event can be claimed without timestamped source evidence.

## Runtime reasoning order

1. Analyze the complete video's speech, scenes, OCR, actions, audio events, and narrative structure.
2. Classify category and sub-niche using the project taxonomy.
3. Identify the candidate moment's audience desire/pain, mechanism, evidence, stakes, and payoff.
4. Retrieve the niche profile and its reasoning-family priorities.
5. Intersect those priorities with hook families supported by evidence inside the candidate window and surrounding context.
6. Generate new wording from source facts and the target platform's constraints.
7. Reject unsupported promises, generic noun-swaps, missing payoffs, and misleading certainty.
8. Rank survivors and retain the reasoning, evidence timestamps, and rejection reasons.

## Current Shopify example

The source video is a YouTube tutorial/how-to plus challenge/experiment. Its verified signals include a $1 setup constraint, free AI tools, a timed challenge, sales, costs, and profit. The evidence-aware selector therefore prioritizes:

- Result First
- Specificity
- Challenge / Test
- Educational Value

It does not select “three powerful tools” merely because that phrase sounds strong; the chosen section describes three rules, not three tools.

## Main artifacts

- `corpus_audit.json`: measured corpus structure and quality risks.
- `niche_profiles.jsonl`: one reasoning-oriented profile for each of 237 niches; no raw hook sentence is copied into a profile.
- `retrieval_policy.json`: required runtime sequence and output fields.
- `config/hook-family-reasoning-v1.json`: editable logic, evidence tags, and failure modes for all 25 families.

The next quality step is a legally usable, human-labeled multi-video evaluation set. Platform analytics should be stored separately and used only after controlling for creator, audience, posting time, and selection bias.
