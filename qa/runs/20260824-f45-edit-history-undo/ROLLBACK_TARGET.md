# Rollback target

Rollback is the source state immediately before the phase-10 F45 implementation
plus `baseline/clip_saas-pre-f45.sql`.

Database image SHA-256:
`C4BE276022501B52D7FB2FD687A13E2CE973069BD6D4F829DFCE69C6A24437A5`

If rollback is explicitly authorized, reverse only the phase-10 F45 source,
schema, migration, API, UI, worker-lineage, tests, and status changes and restore
the named database image. D021 is an approved append-only product decision and
is not removed by an implementation rollback.
