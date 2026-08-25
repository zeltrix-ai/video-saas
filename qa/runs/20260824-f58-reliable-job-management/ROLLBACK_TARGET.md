# Rollback target

Pre-slice database image:
`baseline/clip_saas-pre-f58.sql`

SHA-256:
`F1DDDCC9A735F13807DBA77E2206D49E3D943869910CE52C49CB478FECC4F3FE`

Rollback requires reversing the phase-9 source, schema, API, worker, UI,
tests, documentation, and evidence-index additions listed in
`CHECKSUMS.sha256`, then restoring the database image. Restoring the image is a
destructive operation and was not executed. Existing unrelated files and user
work must be preserved.
