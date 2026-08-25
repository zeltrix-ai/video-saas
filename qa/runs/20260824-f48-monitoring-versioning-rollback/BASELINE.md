# F48 baseline

F48 is Partial. The source has model/policy identifiers, F41 evidence, F45 immutable versions, and F58 jobs, but it has no unified version registry, authoritative workspace release pointer, immutable per-operation release snapshot, structured safe telemetry, measurable alert classification, retention enforcement, or audited promotion/pause/rollback/recovery operations. `GenerationService` selects rows marked `production` directly, so new work cannot be predictably switched through a single release pointer.

Dependency baseline was freshly checked: F41, F45, F58, and the verified non-publication F37 core pass their applicable T0–T3 regressions. One stale F41 test reference to evidence index v3 was confirmed, turned into a static regression, fixed to v4, and rerun green before this F48 implementation.
