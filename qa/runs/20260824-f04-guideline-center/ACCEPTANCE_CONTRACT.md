# F04 pre-implementation acceptance contract

## Hypothesis

For a fixed authorized project and request ID, server-owned validation plus a leased deterministic document job creates at most one immutable guideline version, produces the expected normalized text for each supported frozen fixture, preserves the exact user/workspace/project/version context, and never allows a failed version to become current.

## Frozen inputs

- Manifest: `tests/fixtures/guidelines/manifest.json`
- Manifest SHA-256: `3EC4963BCA0C81B5149CF4020682276DF9A3CF099BFBFEB217670D2E5451F99B`
- Schema: `guideline-fixtures.v1`
- File maximum: 10 MiB (`10485760` bytes)
- Pasted-text maximum: 512 KiB (`524288` bytes)
- Parser candidate: deterministic Python parser `guideline-parser.v1`; no model, prompt, taxonomy, ranker, or renderer changes.

The manifest freezes valid PDF, DOCX, TXT, Markdown, injection-text, corrupt PDF/DOCX, encrypted PDF, empty TXT/Markdown, unsupported EXE, and a 10 MiB + 1 byte oversized TXT fixture.

## Accepted baseline

- Champion evidence: `qa/runs/20260824-f01-f02-f03-project-management/REPORT.md`.
- Accepted statuses: F01/F02/F03/F12 implemented; F37/F58 partial.
- Live schema before this slice: 97 tables, zero guideline tables.
- No guideline API, project UI, deterministic document parser, or `guideline_extract` job type exists.
- Existing queue has no queued/running jobs; historical counts were 42 succeeded and 1 failed.

## Invariants

1. Version number, source content, source checksum, extracted text, and extracted checksum are immutable after successful extraction.
2. A project has at most one current guideline source version; older successful versions remain inspectable drafts/history.
3. Failed/queued/processing versions cannot become current.
4. View/download requires current workspace membership; upload/select requires owner, admin, or editor role.
5. Every job carries server-owned requester, workspace-through-project, project, guideline version, request ID, parser version, and source identity.
6. Completed duplicate requests return the same asset/version/job; concurrent duplicates create at most one set.
7. Expired document leases may be reclaimed up to the declared attempt limit without producing another version or asset.
8. Document contents are escaped, labeled untrusted, and never interpreted as application/model instructions.
9. Document-source selection is not AI rule extraction, rule confirmation, or enforcement.

## Acceptance cases and gates

- F04-AC1: PDF, DOCX, TXT, Markdown, and pasted text produce inspectable deterministic extracted text.
- F04-AC2: corrupt, encrypted, empty, unsupported, oversized, and unreadable inputs fail safely and cannot become current.
- F04-AC3: replacement creates a new version without mutating the prior version; selecting the new source changes only the project current pointer.
- F04-AC4: unauthorized users cannot view/download/upload/select; authorized roles follow least privilege.
- F04-IDEM: completed/concurrent duplicate requests reuse the same asset/version/job.
- F04-CONTEXT: forged cross-account/project/version IDs are rejected and jobs cannot cross projects.
- F04-RECOVERY: an expired running document job is reclaimed and completes once; exhausted work fails closed.
- F04-BOUNDARY: the UI says current document source and explicitly states AI rule extraction/confirmation is not active.
- REGRESSION: F01/F02/F03/F12 T0-T3 suites remain green.

Required evidence: T0, T1, T2, T3 plus locally available authorization, idempotency, isolation, and recovery tests. Zero failures are allowed in the final declared suite.

## Rollback target

- Accepted source/evidence baseline: `qa/runs/20260824-f01-f02-f03-project-management/REPORT.md`.
- Pre-slice database dump: `database-pre-slice.sql`.
- Dump SHA-256: `0A42BCDFB9ECF92E9DB7B4A52A3A0B2CA1A643DCA3E721CE7CBDCEA48F7D0572`.
- The migration will be forward-only. Restore the complete dump only after preserving and explicitly authorizing removal of post-slice work.
