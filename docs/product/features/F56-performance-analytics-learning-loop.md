# F56 — Performance Analytics and Learning Loop

- **Domain:** learning
- **Baseline status (2026-08-23):** partial

## Purpose

Attribute authorized post outcomes to exact clips and variants, then improve reporting, preferences, and gated ranking without unsafe self-modification.

## User workflow

Published artifact or submitted feedback → collect permitted, exactly attributed
records → normalize metrics and feedback categories → show performance with
caveats → update transparent scoped preferences → curate consented evidence for
offline learning → compare a frozen challenger with the champion → authorize or
reject promotion with rollback.

## Functional rules

- Views, watch time, retention, engagement, conversion, and time windows remain platform/source-specific.
- Correlation is not causation; small samples and platform differences are labeled.
- Immediate learning changes retrieval/preferences only within allowed scope; model weights change only through frozen datasets and promotion gates.
- Training eligibility requires provenance and active authorization.
- Product reviews, clip reactions, comments, attachments, and customer media
  follow `../FEEDBACK_AND_LEARNING_CONTRACT.md` and remain ineligible for
  shared learning without explicit applicable consent.
- Consented feedback enters a pending curation pool; redaction, deduplication,
  abuse/poisoning checks, and human validation precede dataset inclusion.
- Raw feedback cannot directly change a prompt, ranker, model weight, renderer,
  policy, or production release pointer.
- Personalization is scoped, source-linked, confidence-bearing, and reversible
  or supersedable.

## AI responsibilities

AI summarizes patterns, suggests hypotheses, and may help label outcomes; it does not silently change production weights.

## Deterministic responsibilities

Connector and feedback ingestion, attribution, dedupe, time windows,
normalization, consent/provenance, preference scope, withdrawal/deletion
handling, dataset eligibility, curation state, and promotion are deterministic.

## Dependencies

- F30
- F40
- F41
- F48
- F55

## Acceptance cases

1. Metrics attach to the exact published variant.
2. Duplicate snapshots do not double count.
3. Revoked/absent training authorization prevents shared-training inclusion.
4. A learning change is evaluated against the prior champion.
5. Raw or merely consented feedback cannot enter a frozen dataset until its
   provenance, minimization/redaction, dedupe, abuse, and human-validation
   gates pass.
6. No raw feedback directly changes production behavior; a shared change
   requires an authorized passing promotion and rollback target.
7. Product feedback without a clip target remains valid but cannot be falsely
   attributed to a candidate, publication, or variant.

## Required tests

T1 attribution/dedupe/consent/eligibility/preference-scope; T2 platform metric,
feedback, withdrawal, deletion, and curation fixtures; T3
submit-personalize-and-consented-pending-curation; T4 offline
champion/challenger plus human review; T5 security/abuse/load; T6 controlled
online checks and rollback.

## Non-goals

Online self-training directly from raw engagement.
