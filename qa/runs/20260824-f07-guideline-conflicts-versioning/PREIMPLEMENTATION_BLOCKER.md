# F07 preimplementation verification and decision blocker

Run date: 2026-08-24

## Previous-slice verification

- The accepted F06 checksum manifest matched all 21 entries before source
  repair.
- Fresh F06 T0/T1/T2 checks passed 11/11, 10/10, and 6/6; the clean-schema
  contract passed.
- The first fresh F06 T3 run reproduced one concurrency defect: one request
  activated the new version while the loser surfaced MySQL deadlock 1213
  instead of the required typed `stale_confirmation` result.
- The existing concurrent-confirmation T3 case was retained as the regression
  test. `CampaignRuleConfirmationService` now maps only transactional
  serialization/deadlock/lock-timeout losers to `stale_confirmation` after
  rollback. The repaired T3 run passed 29/29.
- Current dependent regressions passed: F05 20/20 with the pinned real Qwen
  runtime, F37 core 27/27, F45 19/19, F48 13/13, and F58 16/16.
- F05's saved evidence checksums passed 17/17. Its frozen automatic real-Qwen
  T4 gates remain passed; independent human review remains pending.

Evidence is stored in `reverification/`. The prior F06 run was not rewritten.

## F07 contract blocker

F07 requires an explicit, versioned precedence policy for project, platform,
video, and clip scopes. The canonical package does not define:

1. the direction of precedence among those four scopes;
2. whether a platform rule overrides a project rule only when their predicate,
   subject, and applicable target overlap;
3. the deterministic outcome for contradictory rules at equal specificity.

This blocks acceptance case 2 (platform-specific exception versus project
default) and makes safe activation/conflict classification impossible without
inventing material campaign intent.

## Recommended bounded decision

Use a specificity policy of `project < platform < video < clip`. A matching
more-specific rule may override only the overlapping less-specific rule for
the exact target context. Contradictory rules at equal specificity never use
last-write/newest/category order; they remain blocking until an authorized
user resolves them in a new immutable version. Non-overlapping scopes do not
conflict.

No F07 implementation, migration, status change, or canonical decision-log
entry was started before approval.
