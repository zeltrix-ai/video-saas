# F02/F12/F37 + supporting F58 acceptance contract

Run ID: `20260823-f02-f12-f37-f58-slice`

## Frozen hypothesis

If immutable, server-owned `video_id` is introduced as the scope key and enforced relationally from API through worker, a three-video project can process one exact video without reading or writing sibling-video state.

## Frozen inputs

| Input | Bytes | SHA-256 |
|---|---:|---|
| `qa/runs/20260823-structure-phase3/artifacts/scene-silence.mp4` | 36,722 | `A4D751BE823D78A435D36B6F8C8EFD7CD28325267B94A11F0CEDF4FB481ACBF7` |
| `qa/runs/2026-08-23-full-site-test/fixtures/upload-test.mp4` | 22,554 | `CABC7C31D15838B016832AA20E896BDE825169C149EA72531956A73C16096478` |
| `qa/runs/20260823-confirmed-problem-fixes/artifacts/shopify-first-15s.mp4` | 8,979,169 | `27DE9B4F3B4F0DBF76F397A2F160262A76C926C26C29464842BA7DA2B79B5708` |

## Pre-change baseline

- 18 projects and no project with three primary sources.
- 26 processing jobs, 35 analysis runs, 13 generation runs, 13 edits, and 26 render jobs.
- No `video_id` scope columns.
- Worker source resolution uses project order plus `LIMIT 1`.
- Existing web static checks pass.
- Existing worker/unit suite passes 22/22 in `worker/.venv`.

## Acceptance cases and gates

1. One authorized project contains at least three active videos and each opens independently.
2. Every relevant request/job/analysis/generation/edit/render stores or derives the selected immutable `video_id`.
3. Transcript, candidates, context, edits, outputs, and state cannot cross video scope.
4. Rename and reorder preserve all video IDs; archive affects only the selected video.
5. Each video independently stores `fixed:1`, `fixed:3`, `fixed:5`, or `ai`; new videos default to fixed up-to-3.
6. API and worker reject a ceiling above five and never pad to the requested ceiling.
7. UI displays the documented warning above three.
8. Legacy project-only calls work only for one active video.
9. Outside-workspace and stale cross-video identifiers return 403/404/409 without leaking data.
10. Job progress, attempts, retry identity, and failure remain selected-video scoped.

Required gates are T0 through T3 with zero new assertion failures, zero cross-video relational violations, and complete command/evidence capture in this directory.

## Rollback target

The pre-slice source tree plus `database-pre-slice.sql` captured before migration.
