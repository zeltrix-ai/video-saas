# F06 User Confirmation of Campaign Rules report

Run ID: `20260824-f06-user-confirmation-campaign-rules`

## Outcome

F05 was independently reverified before and after F06 work. Its complete
functional T0-T3 contract remains green with the pinned real
`qwen3-vl:2b-instruct` digest
`ea422f1e73652a95479954d8572d3c8c6022f628ce2d38a1a04aae1b7f2d5300`.
Its 17 saved evidence checksums match. A fresh real-Qwen T3 run passed 20/20,
and a fresh automatic frozen T4 run passed all nine gates. Independent human
T4 review remains pending, so F05 remains **Implemented, not Evaluated**.

F06 now passes its complete functional acceptance contract and required T0-T3
gates and is **Implemented**. It is not Production-ready because T5 staging and
an executed T6 canary/rollback drill are unavailable.

## Frozen hypothesis, inputs, baseline, and rollback

Hypothesis: if confirmation is an atomic server-authorized transition over an
exact immutable F05 proposal batch, with optimistic active-pointer concurrency
and request idempotency, then no proposal can become enforceable without an
authorized user, stale/concurrent requests cannot overwrite a newer active
version, and every later generation can retain the exact confirmed version.

The 11-case non-customer F06 manifest was frozen before implementation at
`evals/manifests/f06-rule-confirmation-v1.json`, SHA-256
`7277C0C780015E9443F4CD710770A9B0F6CC55AD4F7A90E53A6855937F3FCC32`.
The red baseline and original source inventory are in `baseline/`. The rollback
database is `baseline/clip_saas-pre-f06.sql`, SHA-256
`A714B7C07775AEFD024FFCFEB93724536B44B4D773803C6A22E7B75ED203C3CE`.

## Implemented behavior

- Authorized owners, administrators, and editors can review each immutable F05
  proposal as Accepted, Edited, or Rejected; viewers are read-only.
- Material uncertainty remains visibly unresolved until an authorized user
  explicitly accepts it or resolves it through a user-authored edit.
- Confirmation atomically creates an immutable version, immutable version
  items, append-only audit events, and an optimistic active-version pointer.
- Exact confirmer identity and role, workspace/project/campaign, guideline
  version, extraction batch/proposal lineage, source anchor, confirmation and
  extraction release snapshots, schema/prompt/model/policy lineage, time, and
  final rule set are recorded.
- Update and delete triggers protect confirmed versions, items, and audit
  events. Rejected proposals remain visible and non-enforceable.
- Stale and concurrent confirmations fail closed. Identical requests are
  idempotent, and replaying an older request never reactivates history.
- A later confirmation creates a child version without rewriting its parent.
- New generation jobs, runs, resolved-setting snapshots, release contexts, and
  job inputs freeze the exact active confirmed version. Existing work is not
  retargeted by later rule changes.
- Cross-project/workspace references and unauthorized mutations fail closed.
- AI cannot confirm, activate, impersonate a user, supply trusted identities,
  or dispatch executable strings. F06 performs no model call.
- The responsive UI clearly distinguishes Proposed, Needs clarification,
  Accepted, Edited, Rejected, Confirmed, and Active states.

## Database migration

Phase 14 adds five tables: mutable per-user review drafts, immutable confirmed
versions, immutable version items, the authoritative active pointer, and
immutable confirmation events. It adds `campaign_rule_version_id` to F58 jobs,
generation runs, and generation setting snapshots, with exact-context foreign
keys and six update/delete immutability triggers. The current migration and a
fresh canonical-schema import both pass.

## Acceptance and verification results

- F06 T0 static/schema/security/catalog: 11/11 pass; catalog audit has 59
  features and zero violations.
- F06 T1 state/validation: 10/10 pass.
- F06 T2 persistence/context: 6/6 pass; clean schema: PASS.
- F06 T3 full proposal-review-confirm-generation workflow: 29/29 pass.
- Browser: 17/17 checks pass. Desktop 1265x720 and effective mobile 375x844
  have no horizontal overflow, 44 px minimum actions, all seven states, the
  active immutable version, and zero captured console warnings/errors.
- Full regressions: Python unit 81/81, Python component 28/28, PHP unit 50/50,
  PHP database component 43/43, and web/static 232/232 pass.
- Live integrations: F05 20/20, F04 28/28, F58 16/16, F37 core 27/27,
  project management 25/25, project concurrency 5/5, F45 19/19, F48 13/13,
  F36/F38 20/20, and F41 8/8 pass.
- Fresh real-Qwen F05 automatic T4: 9/9 gates pass with frozen manifest hash
  `6C370467F143F96493C116D1A891CA4EEDAB286F6600D5DB409EA40BDF0C2DE8`;
  no fake adapter was used. Latency was 182.554 seconds total / 30.426 seconds
  mean, Python traced peak 0.218 MB, local API cost USD 0.

Final counted automated checks: **698 passed, 0 failed, 0 skipped**. Two
intermediate fail-closed regressions were retained and fixed: the evidence
catalog initially lacked F06, and mutable prior-run artifacts were referenced
by the new index. The v9 index now references stable evidence. No test failure
was silently skipped.

## Honest statuses and limitations

- F05: Implemented at T0-T3; not Evaluated because independent human T4 review
  is pending; not Production-ready.
- F06: Implemented at T0-T3; not Evaluated/Production-ready.
- F37: Partial under D021; publication context remains deferred to F55.
- F45, F48, and F58: remain Implemented at T0-T3 after green regressions.
- F07: unimplemented.
- Automated F05 T4 does not replace independent subjective human review.
- Required T5 multi-user staging, security/load/chaos evidence is unavailable.
- No documented and executed T6 canary/rollback drill exists.

## Recommended next slice

After fresh dependency verification, F07 — Guideline Conflicts and Versioning
— is the next dependency-complete campaign slice. It should add deterministic
conflict precedence/resolution and revalidation without rewriting F05 or F06
history.
