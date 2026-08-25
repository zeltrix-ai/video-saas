# F06 acceptance results

All required F06 functional acceptance cases passed at T0-T3.

1. **No rule is enforceable before confirmation — PASS.** A generation made
   before activation stored a null campaign-rule version; immutable F05
   proposals reported zero enforceable rules.
2. **Edited proposal creates a user-authored confirmed rule with lineage —
   PASS.** The confirmed item retained its exact proposal, extraction batch,
   guideline anchor/version, user, category, scope, and edited wording.
3. **Unauthorized members cannot activate — PASS.** Viewer mutation and
   confirmation returned 403; an outside workspace received 404.
4. **Generation snapshots the exact active confirmed version — PASS.** The
   processing job, generation run, setting snapshot, release context, and job
   input all stored the same immutable version ID.

Additional required cases passed: mixed accept/edit/reject review, explicit
acceptance of material uncertainty, unresolved-uncertainty blocking, stale and
concurrent confirmation rejection, idempotent duplicate confirmation,
historical replay without reactivation, cross-project rejection, confirmed
update/delete immutability, later-version creation, F37/F48 lineage, responsive
desktop/mobile display, and zero browser console warnings/errors.

F05 remained a separate immutable proposal source. F06 made no model call and
provided no path for AI to confirm, approve, activate, or supply trusted IDs.
