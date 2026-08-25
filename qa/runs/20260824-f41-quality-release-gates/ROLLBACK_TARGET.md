# F41 rollback target

The pre-slice database image is `database-pre-slice.sql`, SHA-256
`1CE641F5A6B22BEBBA0C92B414F31F883AFB08972F28BEA3808C27BC4FE1866F`.

No database migration is planned. Rollback reverses only the F41 runtime, CLI,
schemas, registry/index versions, tests, catalog/roadmap/baseline addendum, and
this QA package. The accepted D020/F40 source and evidence remain untouched.
Do not restore the SQL dump for this filesystem-only slice.
