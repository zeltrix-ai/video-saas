# Phase 0 dependency integrity audit

## Outcome

No new implementation slice was started. The next roadmap candidate, F05,
cannot be dependency-complete under the current canonical specifications.
F04 was independently reverified first; see
`qa/runs/20260824-f04-reverification/REPORT.md`.

## Verified dependency graph

- F05 -> F04, F36, F38
- F36 -> F37, F41, F45, F48
- F38 -> F37, F40, F41, F48, F58
- F40 -> F48
- F41 -> F40
- F58 -> F41
- F37 -> F58
- F45 -> F37, F41
- F48 -> F41, F45, F58

The strongly connected Phase 0 group is F37, F40, F41, F45, F48, and F58.
The smallest visible cycle is:

`F40 -> F48 -> F41 -> F40`

Additional paths fold the other members into the same cycle:

- `F48 -> F45 -> F37 -> F58 -> F41 -> F40 -> F48`
- `F48 -> F58 -> F41 -> F40 -> F48`

## Source/evidence verification

- F36 remains missing: current schema has immutable `edit_versions`, but no
  versioned EditPlan schema, allowlisted plan validator/executor, preview,
  lock/stale-version validation, or idempotent plan-application T0-T3 evidence.
- F38 remains partial: the worker separates several functions for ASR,
  structure, Qwen candidate generation, ranking, rendering, and guideline
  parsing, but there is no complete typed stage contract/cache/fallback/resource
  policy and its declared F40/F41/F48 dependencies are not implemented.
- F40 and F41 remain missing: some run-specific frozen fixtures and gates exist,
  but there is no complete frozen multi-niche evaluation system or product-wide
  enforced gate registry.
- F37, F45, F48, and F58 remain partial only within their evidenced subsets;
  those subsets do not satisfy the complete dependencies declared by F36/F38.
- Database tables, helper functions, and saved run files were not treated as
  proof of missing acceptance behavior.

## Smallest safe bootstrap decision

The roadmap already places F40 before F41 and F48. The smallest contract change
that makes that order executable is to remove F48 as an implementation
prerequisite of F40 while preserving F40's own rollback/evidence requirements.
F40 would produce versioned frozen evaluation artifacts; F48 would later consume
those artifacts after F41, F58, F37, and F45 are implemented.

If approved, record an append-only decision (proposed D020), update only F40's
Dependencies section and the machine-readable dependency representation if one
is added, then implement exactly F40 as the next bounded slice. No F05 work
should begin until F36 and F38 later pass their own dependency-complete gates.

The alternative is one oversized bootstrap slice implementing the entire
six-feature strongly connected group together. That is not considered bounded
and is not recommended.

## Partial-feature triggers

- F37 stays Partial until the future F55 slice supplies and verifies exact
  publication context.
- F58 stays Partial until F41 exists and the full cancellation, cross-job
  lease/heartbeat, retry/backoff, checkpoint/resume, dead-letter/review,
  reconnect, resource-limit, and audit contract passes T0-T3; T5/T6 are still
  required for production readiness.
- F38 stays Partial until F40, F41, F48, F58, and the remaining typed pipeline
  acceptance cases pass.
- F45 stays Partial until F37 and F41 are sufficient and full edit-history/undo
  acceptance passes.
- F48 stays Partial until F41, F45, and F58 are sufficient and monitoring plus
  rollback acceptance passes.

## Rollback

This audit made no database or runtime feature change. The only source repair
before the audit was the product-spec validator correction documented in the
F04 re-verification run. Revert that one script hunk and the two F04 evidence
wording additions if rollback is required; do not restore a database dump.
