# Product QA and acceptance matrix

This matrix supplements `docs/AI_TESTING_PLAYBOOK.md`; it does not replace it.

## Universal invariants

| Invariant | Initial gate |
|---|---|
| Model and agent outputs parse against their named schema | 100% |
| Server-derived identity and authorization remain intact | 100% |
| Media timestamps and intervals stay inside source bounds | 100% |
| User locks are preserved | 100% |
| Confirmed mandatory/prohibited campaign rules are enforced | Zero critical violations |
| Ready outputs decode and satisfy the selected render preset | 100% |
| Failed or uncertain critical checks are withheld | 100% |
| Every edit and repair points to a previous recoverable version | 100% |
| Every promoted version has an identified rollback target | 100% |

## Feature-domain gates

| Domain | Required evidence before implemented | Additional evidence before evaluated/production-ready |
|---|---|---|
| Project/context | Ownership, selected-video isolation, inheritance, idempotency, concurrency tests | Staging authorization, retry, cancellation, and load |
| Platform jobs | Allowlisted states/stages, atomic claim, lease/heartbeat, monotonic progress, checkpoint/resume, bounded retry/backoff, cancellation, dead-letter/review, resource policy, audit, and exact reconnect | Staging concurrency/load/chaos, security review, canary telemetry, and rollback drill |
| Platform release control | Complete-or-explicitly-unavailable lineage, versioned safe telemetry, immutable registry/snapshots/audit, authorized idempotent pointer controls, rollback-target enforcement, retention, systemic-vs-isolated alerts, and historical-lineage preservation | Multi-user staging alert and rollback drills, load/chaos, security review, and executed canary/rollback |
| Structured plan boundary | Strict versioned schemas, server-owned context, allowlisted actions/parameters, bounds/lock/policy/version checks, accurate preview, confirmation, idempotency, zero-side-effect rejection, immutable edit lineage, and model-boundary security review | Adversarial multi-user staging, full renderer inspection, canary telemetry, and rollback drill |
| Specialist pipeline | Typed/versioned stage contracts, exact lineage, honest partial evidence, required/optional failure policy, scoped cache/invalidation, F58 job controls, safe F36 handoff, deterministic render, and QA handoff | Frozen real-model quality/human review, staging chaos/load/cancellation, and executed canary/rollback |
| Guidelines | Parser fixtures, exact-version anchors, strict proposal schemas, injection resistance, evidence grounding, uncertainty/inference/conflict labels, immutable idempotent batches, proposal-versus-confirmed separation, authorized review states, explicit material-uncertainty disposition, immutable active versions, stale/idempotent confirmation, exact generation snapshots, deterministic D022 precedence/conflict matrix, blocking activation, immutable resolution lineage, and append-only explicit revalidation | Real-model multi-format human review; zero critical rule regressions by campaign slice; staging retry/cancel/isolation and concurrent-user confirmation/resolution drills |
| Video understanding | Deterministic synthetic timestamps, speaker/scene/OCR fixtures, cache invalidation | Frozen multi-niche and multilingual accuracy slices plus human review |
| Discovery/ranking | Grounding, bounds, constraint, dedupe, abstention, and score-calibration tests | Paired human preference; acceptable-clip rate; per-niche regressions reviewed |
| Editing/chat | EditPlan schema, allowlist, locks, confirmation, undo, equivalence with manual controls | Adversarial prompt review, task-success evaluation, latency/cost report |
| Renderer/creative | Deterministic plans, safe media paths, layout compatibility, caption/audio tests | Full rendered inspection by layout, aspect ratio, speaker, and source type |
| ClipGuard/repair | Typed failures, known-bad fixtures, attempt bounds, false-pass prevention | False-positive/negative review, chaos cases, canary alerts and rollback |
| Collaboration/publishing | Role authorization, F37 core identity, exact destination and approved artifact/version identity, approval state, timezone-aware idempotent schedule/cancel/reschedule tests | Sandbox/staging platform tests, cancellation, rate limits, audit review |
| Analytics/learning | Server-owned feedback identity, exact optional target attribution, rating/category validation, idempotent receipts, consent/provenance, scoped reversible preferences, dedupe, withdrawal/deletion handling, curation and experiment assignment tests; raw feedback cannot directly change production behavior | Human-curated frozen data, poisoning/abuse review, offline champion/challenger analysis, authorized promotion with rollback, and controlled canary |
| Mobile | Keyboard, touch targets, responsive state, no overflow, media playback | Device/browser matrix and accessibility review |

## Clip quality scorecard

Track, but do not collapse into one unqualified average:

- Candidate grounding precision.
- Standalone comprehensibility.
- Hook truthfulness and strength.
- Payoff completeness.
- Boundary acceptability.
- Caption word accuracy, timing, and readability.
- Reframe subject coverage and stability.
- Layout-content compatibility.
- Batch semantic and visual diversity.
- Campaign compliance.
- First-pass technical QA rate.
- Final Ready rate after bounded repair.
- Human acceptable-clip rate.
- Time to first acceptable clip.
- Latency, peak memory, GPU utilization, and cost per source minute.

Thresholds beyond universal invariants must be baselined on the frozen corpus before being fixed. No aggregate improvement excuses a critical regression or a severe niche/language/media slice regression.

## Required failure fixtures

- Multiple videos in one project with similar filenames.
- Wrong or stale selected `video_id`.
- Transcript with low confidence, overlapping speakers, and code-switching.
- Guideline with contradictory mandatory and prohibited statements.
- User says “change the layout but do not touch captions or music.”
- No qualifying source moment.
- Duplicate candidates with different wording but the same meaning.
- Burned-in captions under proposed generated captions.
- Screenshare plus two speakers and rapid turn-taking.
- Missing font, missing audio, black frames, frozen frames, A/V drift, clipping, and out-of-safe-zone text.
- Automatic repair that fails repeatedly.
- Retry after worker interruption and duplicate request submission.
- Approval or publication attempted against a stale edit version.
- Duplicate feedback submission, cross-project target, malicious review text,
  absent/withdrawn training consent, and an attempted raw-feedback production
  update.

## Documentation status gates

- `partial` may be recorded from repository evidence without promotion.
- `implemented` requires passing acceptance cases and T0-T3 evidence.
- `evaluated` requires affected T4 gates and human review.
- `production-ready` requires affected T5 gates plus a documented T6 canary and rollback plan.
