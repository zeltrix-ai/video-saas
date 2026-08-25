# takeclipps exhaustive local-app audit acceptance

## Hypothesis

Every enabled user-visible control and every implemented local API connection produces the intended observable UI, HTTP, database, queue, or media result without a browser error, authorization leak, invalid state transition, orphaned relational data, or unplayable output.

## Frozen inputs

- Video: `qa/runs/20260823-structure-phase3/artifacts/scene-silence.mp4`
  - SHA-256: `A4D751BE823D78A435D36B6F8C8EFD7CD28325267B94A11F0CEDF4FB481ACBF7`
- Music: `qa/runs/20260823-audio-beat-phase2/artifacts/120bpm-click.wav`
  - SHA-256: `CD1261969027B923DA0E862BE0218ADAAE37B29CDCA9056D5EBD41880420BF91`
- Application: the files present under `web/`, `worker/`, `database/`, and `scripts/` at run start.
- Base URL: `http://127.0.0.1/takeclipps/`

## Gates

1. All enabled static and dynamic buttons, links, fields, switches, tabs, file inputs, media controls, filters, exports, and navigation routes are exercised on desktop and mobile.
2. Every PHP API route is exercised with its supported method and representative invalid input; all protected object routes reject a different workspace/user with 404 or 403.
3. The local upload -> database -> queued job -> Python worker -> Whisper -> Qwen -> candidate validation/ranking -> FFmpeg output path reaches a terminal state.
4. A candidate edit with captions and music reaches a terminal render state and yields a decodable vertical MP4 with audio.
5. MariaDB schema validation passes and tested relations contain no orphans.
6. Desktop and mobile layouts have no horizontal overflow, visible enabled controls have accessible names, and browser console errors remain zero.
7. Account deletion is tested only through the cancellation/invalid-confirmation boundary; no valid erasure request is submitted and no existing user data is erased.

## Declared non-passing product gaps

- Secure YouTube/cloud-link import is visibly disabled.
- External OAuth and social publishing adapters are absent.
- Shared ClipRank training/evaluation/promotion is not a running worker.
- Final account-erasure processing is not implemented.

These are recorded as product gaps, not silently counted as working controls.
