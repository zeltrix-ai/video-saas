# Feedback and learning contract

This shared contract defines how F30, F54, and F56 collect reviews and use
them to improve takeclipps without unsafe automatic training. It does not add a
new feature ID or change the retained 59-feature manifest.

## Feedback types

The product keeps these records distinct even when they are shown in one
feedback experience:

- **Product feedback:** an optional 1-5 rating, category, note, and approved
  attachment about the application itself.
- **Clip feedback:** viewed, selected, liked, disliked, rejected, exported, a
  reason/category, and an optional note attached to the exact candidate or
  immutable clip/edit version.
- **Review feedback:** timestamped or region-specific comments, change
  requests, approvals, rejections, replies, and resolution state attached to
  an exact immutable version.
- **Outcome evidence:** permitted platform-specific performance snapshots
  attributed to an exact publication and variant.

Product feedback may have no clip target. Any feedback that names a project,
video, candidate, clip, edit, render, publication, or variant must use
server-validated F37 context and exact immutable version identity.

## User workflow

User chooses **Give feedback** from the application, candidate results, clip
review, or export surface
→ selects a category and optional rating
→ writes a note and optionally attaches an approved image
→ sees whether the feedback is private product feedback, project review
feedback, or eligible learning data
→ submits once under a client-generated idempotency key
→ receives a feedback receipt and can view its status where applicable.

Authorized team members may triage a feedback record as New, Reviewing,
Planned, Resolved, or Closed without rewriting the original submission.
Review comments retain their existing open/resolved workflow and immutable
version relationship.

## Collection and storage rules

- The server derives the submitting user, workspace, and every applicable
  product object or version relationship. Client or model output cannot supply
  trusted identity.
- Ratings are integers from 1 through 5 when present. Category keys, source
  surfaces, actions, and workflow states are versioned allowlists.
- A note is bounded plain text. It is treated as untrusted input and cannot be
  executed as a prompt, command, path, URL, SQL, markup, or renderer argument.
- Attachments are optional, explicitly selected by the user, type/size
  allowlisted, malware-scanned where applicable, and stored through the normal
  authorized media path. Attaching source media is not implicit consent to
  training.
- Repeated submissions with the same authorized scope and client event ID are
  idempotent. Conflicting reuse fails closed.
- Original feedback, consent decisions, provenance, triage changes, dataset
  eligibility decisions, and resolution events remain auditable.
- Users must be told what is stored, whether it affects only their experience,
  and whether it is eligible for shared improvement.

## Improvement boundaries

Feedback can improve the product through two separate paths:

1. **Scoped personalization:** deterministic preference updates may affect the
   submitting user or explicitly authorized workspace quickly. The preference
   names its source feedback, scope, effective time, confidence, and a way to
   reset or supersede it.
2. **Shared-system improvement:** feedback enters only a pending curation pool.
   It cannot directly change prompts, ranking policy, production model weights,
   or release pointers.

Shared-system eligibility requires all of the following:

- explicit active consent for the applicable scope;
- documented provenance, purpose, retention, and deletion handling;
- minimization and redaction of personal or customer information;
- authorization for any derived text or media sample;
- deduplication, poisoning/abuse checks, and human validation;
- separation from frozen test sets and source/creator leakage checks;
- a versioned frozen training or evaluation dataset;
- offline champion/challenger evaluation through F40 and F41;
- an authorized, auditable promotion with an F48 rollback target;
- required T5/T6 gates before a production-wide change.

Denied, absent, expired, or withdrawn consent prevents new shared-training
inclusion. Withdrawal and deletion requests follow recorded provenance so
eligible pending data can be excluded or removed as required. Raw reviews,
engagement, comments, and customer media never trigger online self-training.

## Responsibilities by feature

- **F30:** feedback entry points, exact target/version attribution, authorized
  storage, idempotent receipts, and export/result-surface collection.
- **F54:** exact-version team/client comments, change requests, approvals,
  replies, resolution, notification, and scoped review access.
- **F56:** consent and provenance, preference updates, feedback analytics,
  curation eligibility, dataset construction, champion/challenger evaluation,
  promotion evidence, and rollback linkage.

## Shared acceptance cases

1. A user can submit categorized product feedback with an optional rating and
   note, and the stored record has server-derived identity and an idempotent
   receipt.
2. Clip feedback and review comments point to the exact candidate or immutable
   version; cross-project or stale target references fail closed.
3. A duplicate client event does not create duplicate feedback, preferences,
   training examples, or notifications.
4. Personalization records the source feedback and remains inside its approved
   user/workspace scope.
5. Missing, denied, or withdrawn consent prevents shared-training eligibility.
6. Consented feedback remains pending until provenance, redaction,
   deduplication, abuse, and human-validation gates pass.
7. Raw feedback cannot directly change a production prompt, ranker, model,
   renderer, policy, or release pointer.
8. A proposed shared learning change must beat or safely match the prior
   champion at its declared gates, preserve critical slices, and retain a
   rollback target before promotion.
9. Original submissions and subsequent triage, resolution, eligibility, and
   promotion decisions remain auditable without rewriting history.

## Required evidence

- T0 schema, allowlist, privacy/security, documentation, and attachment-policy
  validation.
- T1 rating/category validation, idempotency, consent, eligibility,
  preference-scope, and state-transition tests.
- T2 authorized persistence, exact-target attribution, duplicate-event,
  withdrawal/deletion, notification, and curation fixtures.
- T3 submit-review-triage-personalize and consented-pending-curation workflows.
- T4 frozen champion/challenger analysis and human review for any shared
  behavior or model change.
- Affected T5 security, concurrency, abuse, and load gates plus a T6
  canary/rollback plan before production-wide learning promotion.

## Non-goals

- Automatically training on every review.
- Treating a rating or engagement event as objective ground truth.
- Reusing customer media or private review text without explicit applicable
  authorization.
- Allowing AI to approve its own dataset, evaluation, or production release.
