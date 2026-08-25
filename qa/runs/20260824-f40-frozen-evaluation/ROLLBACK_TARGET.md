# F40 rollback target

The pre-slice database image is `database-pre-slice.sql`, SHA-256
`DFC693980EA25F267598558A040118155F7670B38B7F0683D0F3F46228DCB13B`.

No migration was applied. To roll back F40, reverse the D020/F40 documentation
hunks, restore the prior product-spec validator logic only if the approved
dependency correction is also being revoked, and remove the F40 runtime,
fixtures, schemas, manifest, tests, and QA package listed in `REPORT.md`.

Do not restore the SQL image merely to remove this filesystem-only feature.
If a destructive restore is ever explicitly authorized, preserve all user and
QA work created after the dump first.
