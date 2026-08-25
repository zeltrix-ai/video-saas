# takeclipps XAMPP live-pipeline run

## Identity

- Run ID: `20260823-020500-xampp-live-pipeline`
- Operator: Codex
- Hypothesis: the existing E-drive XAMPP stack plus a MariaDB queue and Python worker can turn one uploaded MP4 into database-backed, grounded, playable vertical previews without the frontend demo fallback.
- Decision: accept as the local MVP vertical slice; do not treat it as a T4-quality model release.

## Frozen inputs

- T3 fixture: `qa/runs/2026-08-23-full-site-test/fixtures/upload-test.mp4`
- Fixture SHA-256: `cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478`
- Real Qwen integration source: existing authorized local `data/inputs/video1.mp4`; no copy is stored in this QA folder.
- Candidate schema: `candidate-v1`
- Renderer: `vertical-720x1280-h264-v1`

## Environment

- Apache 2.4.58 / PHP 8.2.12 at `E:\Xamppp`
- MariaDB 10.4.32, 86 imported tables
- Python 3.11 project venv at `worker\.venv`
- Faster-Whisper 1.2.1, `tiny.en`, CPU int8
- Ollama 0.32.15 with `qwen3-vl:2b-instruct` on the RTX 3050 Laptop GPU (4 GB)
- FFmpeg 9.0

## Gates and results

| Gate | Invariant | Result | Pass? |
|---|---|---|---|
| XAMPP health | PHP and MariaDB return HTTP 200 | local and LAN health both returned 200 | yes |
| Schema | clean MariaDB import | 86 tables imported and seeded | yes |
| Invalid upload | non-video rejected before asset creation | HTTP 422 | yes |
| Valid upload | project, asset, and primary-source rows created | HTTP 201 | yes |
| Queue | durable allowed state transition | queued -> running -> succeeded, 100% | yes |
| Silent ASR | no invented transcript | zero speech segments; explicit no-speech candidate | yes |
| Model output safety | timestamp/evidence validation | unsupported evidence unit case rejected; bounds clamped; minimum duration enforced | yes |
| Real Qwen | structured multimodal candidate survives validation | truthful 0-15s Shopify opening candidate | yes |
| Render | complete vertical MP4 | H.264/AAC, 720x1280, 15.000s, full decode pass | yes |
| Media API | seekable authorized stream | HTTP 206, correct 1,024-byte range | yes |
| Browser E2E | upload to playable result | passed; media readyState 4, no console errors | yes |
| Mobile | no horizontal overflow at phone width | 390px viewport, bottom nav visible, side nav hidden | yes |
| Refresh recovery | results reload from MariaDB | candidate and playable video restored after reload | yes |
| Existing regression suite | unit/component/static gates | 12 unit, 4 component, all web foundation checks passed | yes |

## Results

- Silent two-second T3 job completed in about 12 seconds after the Whisper model was cached.
- First 19m36s CPU transcription took about 3m20s on this machine. Later generations reused the saved transcript.
- Cached-transcript Qwen + validation + render job completed in 23 seconds.
- Final real-source candidate: 15 seconds, score 89.014, grounded at source 0-15000 ms.
- Final preview: 2,510,333 bytes, 720x1280, H.264/AAC, decode clean.
- External API cost: $0. All model inference was local.
- Human subjective review: not performed in this run. The output is technically valid and grounded, not yet proven “best” across niches.

## Confirmed failures fixed during the run

1. MariaDB rejected the MySQL-8-only collation. The schema now uses portable `utf8mb4_unicode_ci`.
2. A missing optional generation mode caused PHP to insert null. A default-value regression fix was applied.
3. The first multimodal request exceeded the 8,192-token context. Sampling was reduced to two 336px frames and focused contiguous transcript windows.
4. The browser lost the active result/job after refresh. Active IDs are now persisted and the page reloads database state.
5. PHP and worker timestamps used different session time zones. Both database sessions now explicitly use UTC.
6. A transient database stop killed an idle worker. The worker loop now retries MariaDB and reconnects before stage writes.

## Known MVP limitations

- No burned dynamic captions yet.
- No scene/shot detector, audio-event detector, beat tracker, face tracker, or beat-synced effects yet.
- ClipRank is a transparent rule baseline, not a trained learning-to-rank model.
- Qwen sees focused transcript windows and two sampled frames, not dense temporal visual evidence.
- URL importing is intentionally blocked in the UI until a safe downloader/SSRF boundary is implemented.
- Subjective quality still needs the frozen multi-niche corpus and paired human review required for T4.

## Decision

- [x] Accept local MVP vertical slice
- [ ] Claim production readiness
- [ ] Claim best-in-class clip quality

Rollback: remove the XAMPP junction or stop the launcher processes; source code and data stay in `E:\Clip SAAS`. The previous static preview remains available independently.
