# Confirmed-problem fix acceptance

## Hypothesis

If takeclipps enforces project access before candidate lookup, exits the authenticated auth route, treats captions as confidence-bearing editable data, suppresses duplicate captions when source text is already present, and replaces the native deletion prompt with an accessible modal, then the five confirmed audit defects will no longer reproduce without regressing the frozen API, worker, database, Qwen, or render workflows.

## Frozen inputs

- API/UI audit implementation and fixtures from `qa/runs/20260823-full-app-audit/`.
- Silent structural fixture SHA-256 `A4D751BE823D78A435D36B6F8C8EFD7CD28325267B94A11F0CEDF4FB481ACBF7`.
- 120 BPM fixture SHA-256 `CD1261969027B923DA0E862BE0218ADAAE37B29CDCA9056D5EBD41880420BF91`.
- Existing project-3 Shopify source and its first 15 seconds for caption comparison.

## Gates

1. Cross-user candidate lookup returns 404 and the API audit reaches 72/72.
2. A successful local session on `#auth` routes to Home; unauthenticated production behavior remains Auth.
3. Caption cues expose confidence, can be corrected in the editor, and corrected text is stored in an immutable new edit version.
4. Auto source-text policy does not burn a duplicate caption layer on the project-3 source; Force mode remains available.
5. Default local ASR is upgraded from `tiny.en` to `small.en`, model provenance is recorded, and old-model transcripts are not silently reused.
6. Account deletion uses an accessible in-app dialog; `window.prompt` is absent; cancel/invalid confirmation performs no request.
7. Existing unit/component/static/API/browser/database/Qwen/render gates remain green.

## Safety

- No valid account-erasure request is submitted during testing.
- Existing edit versions remain immutable.
- Customer/private media is not copied outside local storage.
- Model output never directly becomes SQL, a path, or an FFmpeg command.
