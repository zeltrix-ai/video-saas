# Rollback target

The exact pre-slice database image is:

- `database-pre-slice.sql`
- SHA-256 `E05BA74BCE111D2194FAA45131C82E81282A526A2B02AED659E1E458A68E85E4`

The workspace is not a Git repository, so source rollback is the explicit reversal/removal of the implementation files listed in `REPORT.md`, followed by restoring that SQL image into `clip_saas`. Do not restore the database dump without first preserving any user work created after 2026-08-23 23:24 Asia/Dhaka.

The migration is intentionally forward-only. Do not hand-delete columns or `project_videos` from a database containing post-slice work; restore the complete pre-slice image only when destructive rollback is explicitly authorized.
