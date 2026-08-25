# F01/F03 and actionable F02 acceptance contract

Run ID: `20260824-f01-f02-f03-project-management`

## Falsifiable hypothesis

If project creation/upload idempotency, typed project-default resolution, immutable generation snapshots, and batch child-job creation are enforced transactionally with server-owned IDs, concurrent or replayed operations will create no duplicate projects/assets/jobs, overrides will never leak across sibling videos, archived videos cannot enter new batches, and changing defaults cannot mutate an existing generation.

## Frozen inputs

| Input | Bytes | SHA-256 |
|---|---:|---|
| `qa/runs/20260823-structure-phase3/artifacts/scene-silence.mp4` | 36,722 | `A4D751BE823D78A435D36B6F8C8EFD7CD28325267B94A11F0CEDF4FB481ACBF7` |
| `qa/runs/2026-08-23-full-site-test/fixtures/upload-test.mp4` | 22,554 | `CABC7C31D15838B016832AA20E896BDE825169C149EA72531956A73C16096478` |
| `qa/runs/20260823-confirmed-problem-fixes/artifacts/shopify-first-15s.mp4` | 8,979,169 | `27DE9B4F3B4F0DBF76F397A2F160262A76C926C26C29464842BA7DA2B79B5708` |
| `tests/fixtures/invalid-video.mp4` | 73 | `25B16F5081B7275E5E154BCCB0B85849A451FB048879BBDE41170DD810B2415D` |

## Verified baseline

- Accepted prior slice: `qa/runs/20260823-f02-f12-f37-f58-slice/`.
- F12 static contract passes 26/26 and the live database has zero requested counts outside 1–5.
- Empty-project creation exists only as a non-idempotent API; no customer workflow exposes it.
- Upload-to-new and upload-to-existing-project work, but upload retries are not idempotent.
- Individual exact-video select/rename/reorder/archive is implemented; batch child jobs and local race evidence are missing.
- No project-default, video-override, effective-source, or generation-settings snapshot persistence/API/UI exists.

## Acceptance cases

1. Create an empty authorized project from the UI/API; replaying its request ID returns the same project.
2. Add the first and later videos to that project; a completed upload replay returns the same video/asset without duplicate storage or database rows.
3. Reject a malformed upload before analysis with a recoverable, content-safe explanation.
4. Three videos open independently and show the selected immutable video ID.
5. Rename/reorder preserve IDs; archive/removal preserves siblings and rejects unsafe races.
6. Project defaults are editable and every effective setting visibly reports `inherited` or `overridden`.
7. An override affects only its selected video; reset resolves immediately to the current default.
8. A generation stores the fully resolved settings and source metadata; later default changes leave that snapshot byte-for-byte unchanged.
9. An explicit batch over active authorized video IDs creates one traceable child generation/job per video; replay creates none; invalid/archived/foreign IDs cause zero batch side effects.
10. Concurrent/replayed create, upload, reorder, and archive operations preserve uniqueness, ownership, stable identity, and valid order.
11. Existing single-video project-only behavior continues to work.
12. F12 remains fixed/AI per-video, defaults to 3, caps at 5, warns above 3, and permits fewer returned candidates.

## Required gates

- **T0:** migration/fresh schema, constraints, source/static checks, PHP/JS/Python syntax, documentation/evidence links.
- **T1:** typed resolver validation, precedence, reset, snapshot, idempotency and batch planning invariants.
- **T2:** database/API persistence, ownership, duplicate request, and invalid batch behavior with deterministic fixtures.
- **T3:** live XAMPP empty project → three uploads → defaults/override/reset → generation snapshot → batch → archive flow.
- **Local higher-tier probes:** parallel duplicate create/upload and archive/reorder/batch races. These are local evidence, not staged T5.

## Pass/fail gates

- 100% required assertions and zero prior-regression failures.
- Zero duplicate completed project/upload/batch requests.
- Zero cross-project/video foreign-key or ownership violations.
- Zero child jobs for archived, unselected, duplicated, or unauthorized videos.
- Override changes exactly one video; reset uses the current project revision.
- Existing generation snapshots remain unchanged after default mutation.
- All F12 3/5/default/ceiling checks remain green.
- Desktop and 390 px mobile manager/default/override/batch workflows have no horizontal overflow or browser errors.

## Rollback target

`database-pre-slice.sql`, SHA-256 `C79DC7B03404C647F9F92167FD7501D79023434E13B8A8DBC8C3563F171A42E7`, plus the final changed-file manifest. Preserve user work created after this dump before any destructive restore.
