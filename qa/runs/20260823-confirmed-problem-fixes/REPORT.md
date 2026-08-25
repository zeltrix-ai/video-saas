# Confirmed-problem fix report

Run: `20260823-confirmed-problem-fixes`  
Date: 2026-08-23 (Asia/Dhaka)

## Outcome

All five defects confirmed by the preceding full-app audit are fixed and no longer reproduce.

- API audit: **72/72 passed**.
- Python unit/component tests: **26/26 passed**.
- Confirmed-fix static gates: **11/11 passed**.
- Foundation/PWA gates: **17/17 passed**.
- PHP lint: **28/28 files passed**.
- Database: **90 tables**, **156 foreign keys**, **0 orphans**, **0 missing referenced media files**.
- Browser: authenticated `#auth` routing passed; deletion cancel/invalid confirmation passed with no JavaScript dialog; caption correction persisted; mobile editor and dialog had no horizontal overflow; browser error log was empty.
- Live Ollama/Qwen test returned a grounded, schema-valid Shopify candidate from the upgraded transcript.

## Defect closures

1. `candidates.php` now authorizes the project before querying candidates and returns 404 for cross-user project IDs.
2. A successful local session now leaves `#auth` and routes to Home. The service-worker shell cache was advanced to `v9` so the routing fix is not hidden by a stale first load.
3. Faster-Whisper now defaults to `small.en`; transcript analyses record the model-version foreign key and old-model transcripts are not silently reused. Caption cues store confidence and can be edited before render without changing their immutable timing.
4. The renderer samples the reframed clip for persistent source text. Auto mode suppresses a duplicate caption layer; forced captions support top/bottom placement. The UI exposes both decisions and reports the render outcome.
5. Account deletion now uses a labeled native dialog with keyboard focus, exact `DELETE` validation, cancel behavior, and no `window.prompt()` dependency.

## Real Shopify acceptance clip

`small.en` transcribed the first 15 seconds as:

- “People are making thousands of dollars each month in passive income by dropshipping products from AI-built Shopify stores.”
- “I've made millions of dollars with dropshipping.”
- “I've been able to make hundreds of thousands of dollars with AI.”
- “$500 a day working from home or even …”

Project 3 / candidate 5 was corrected through the live editor and rendered as immutable edit version 7 (`edit_version_id=18`). The renderer detected source text in 6 of 7 sampled frames and stored `source_text_detected=1`, `rendered_in_output=0`, so the original graphics remain without a second overlapping caption layer.

Output: `data/outputs/project-3/edit-version-18.mp4`  
SHA-256: `C41E9DEFFFF245D1CE5E3B92E6B0D9FA0B461F4C85A8C625E2FEDA723880BECD`

Media validation: H.264/AAC, 720×1280, 30 FPS, start time 0.000, duration 15.000 seconds. The first five seconds yielded ten distinct 2-FPS frame hashes, rejecting the previous opening-freeze symptom.

## Declared product integrations

The earlier audit's provider-dependent product gaps—YouTube/cloud import, external OAuth/publishing, and social scheduling—are not part of these five confirmed defects and remain deliberately unavailable until provider credentials, policies, and target accounts are supplied. No fake or insecure provider connection was introduced.
