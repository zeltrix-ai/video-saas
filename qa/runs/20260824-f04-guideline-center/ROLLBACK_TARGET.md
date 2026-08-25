# Rollback target

## Source baseline

Return the F04 source changes listed in `REPORT.md` to the accepted state evidenced by:

`qa/runs/20260824-f01-f02-f03-project-management/REPORT.md`

The repository has no Git metadata available in this workspace, so there is no commit hash to cite. Preserve unrelated user work and use file-level reversal only.

## Database baseline

- File: `database-pre-slice.sql`
- SHA-256: `0A42BCDFB9ECF92E9DB7B4A52A3A0B2CA1A643DCA3E721CE7CBDCEA48F7D0572`

Migration `20260824_phase8_guideline_center.sql` is forward-only. Do not hand-drop F04 tables or columns from a database containing guideline versions or post-slice processing jobs. A complete restore would remove post-slice work and therefore requires preserving that work and explicit authorization before restoring the dump.

Stored originals live under server-generated `data/guidelines/workspace-*/project-*` keys. Database restoration and storage restoration must remain consistent.
