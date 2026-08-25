# F45 predeclared acceptance contract

## Falsifiable hypothesis

If edit commits use a server-authorized immutable version service with an exact
F37 core snapshot and optimistic parent check, then a deterministic two-video
fixture will preserve complete lineage, make undo append-only and undoable,
reject stale/cross-context writes, distinguish drafts and repair versions, and
leave all F37-core/F58 regressions green with zero required T0-T3 failures.

## Invariants and cases

1. Each edit has exactly one root. Every later committed manual, chat,
   regeneration, repair, undo, or restore version has a valid same-edit parent,
   actor/request source, exact authorized context, action/instruction, affected
   and preserved/locked properties, component versions, timestamps, checksum,
   and append-only QA references.
2. Undo/restore never updates or deletes a version; it appends a version copied
   from the selected checkpoint. Restoring the pre-undo checkpoint makes undo
   itself undoable.
3. A request whose expected parent is not the current server pointer returns a
   typed 409 and creates no version, render, or job.
4. Draft autosaves live only in `edit_drafts`; they do not increment committed
   history. Repair and conversational sources cannot be forged by public/model
   input and remain visibly distinguishable when created by trusted paths.
5. Workspace membership and exact project/video/clip/version joins reject
   outsider, cross-project, and cross-video access without disclosing data.
6. Duplicate commit request IDs replay one immutable version. Render jobs remain
   scoped to the committed edit version and retain F58 behavior.
7. Existing single-video behavior and verified F37 core and F58 contracts remain
   green.

## Required tiers and measurable gates

- T0: canonical specs/dependency graph, D021 consistency, schema/migration/static
  contract, PHP/JS/Python/JSON/PowerShell syntax all pass.
- T1: deterministic state, source authorization, property diff, checksum,
  graph/concurrency/restore rules all pass.
- T2: live persistence, immutable lineage, context joins, draft separation,
  idempotency, and trusted-source component cases all pass.
- T3: upload → generation → regeneration root → draft → two manual commits →
  stale rejection → undo → undo-of-undo → repair lineage and cross-video/auth
  rejection passes with zero failed checks; F37 and F58 regressions pass.
- Required pass threshold: 100% of declared critical identity, history,
  immutability, authorization, idempotency, and concurrency checks; zero required
  skips or failures.
- T5 concurrent-user staging and T6 canary are not available and cannot support a
  Production-ready claim.

## Rollback

See `ROLLBACK_TARGET.md`; the database image SHA-256 is
`C4BE276022501B52D7FB2FD687A13E2CE973069BD6D4F829DFCE69C6A24437A5`.
