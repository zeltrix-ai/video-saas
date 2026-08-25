# Rollback target

The accepted source baseline is the state documented by:

- `qa/runs/20260823-f02-f12-f37-f58-slice/REPORT.md`

The exact pre-slice database image is:

- `database-pre-slice.sql`
- SHA-256 `C79DC7B03404C647F9F92167FD7501D79023434E13B8A8DBC8C3563F171A42E7`

The workspace is not a Git repository, so source rollback is the explicit reversal/removal of the files listed in this run's `REPORT.md`, followed by restoration of that complete SQL image. There is no honest commit hash to cite.

Migration `20260824_phase7_project_management.sql` is forward-only. Do not hand-drop Phase 7 columns or tables from a database containing post-slice projects, uploads, overrides, snapshots, or batch jobs. Before any destructive rollback, preserve all work created after the dump and obtain explicit authorization to restore the complete database image.
