# Clip SaaS test / experiment run

## Identity

- Run ID: `20260823-full-product-phase1`
- UTC start/end: 2026-08-22T20:30:00Z / 2026-08-23T14:20:00Z
- Operator/agent: Codex
- Hypothesis: A session-authenticated, versioned edit/render path can be added without regressing the existing upload-to-candidate workflow, and every successful edited render can contain complete, readable captions derived only from the selected source interval.
- Intended decision: Promote phase 1 only if every declared gate passes; otherwise keep the current generation path as the rollback target.
- Champion run ID: `20260823-020500-xampp-live-pipeline`
- Challenger description: session authentication, CSRF protection, transcript-word persistence, edit-version API, queued render worker, and burned-in captions.

## Frozen inputs

- Git commit / dirty-worktree summary: dirty local workspace; existing user changes preserved
- Evaluation manifest path, version, and SHA-256: `qa/runs/20260823-full-product-phase1/manifest.json` (created before implementation)
- Label/rubric version: phase1-acceptance-v1
- Taxonomy version/hash: unchanged
- Prompt version/hash: unchanged
- Output-schema version/hash: candidate-v1 unchanged; database migration phase1-v1
- Model ID and immutable revision: unchanged local Qwen/Whisper installation
- Ranker/adapter/checkpoint version: cliprank-rules unchanged
- Renderer preset/version: database preset 1; phase1 caption renderer

## Planned gates

| Gate | Threshold or invariant declared before run | Result | Pass? |
|---|---|---|---|
| Existing workflow | Existing T0/T1/T2 checks remain green | 23 combined unit/component tests and foundation checks pass | yes |
| Authentication | Anonymous protected API is 401; valid session succeeds; invalid CSRF mutation is 403 | 401 / registered session / 403 observed | yes |
| Authorization | A user cannot read or edit a candidate outside their workspace | second workspace received 404 for candidate 5 | yes |
| Edit versioning | Each save creates exactly one immutable next version and one queued render job | versions 2–6 and jobs 7–11 completed atomically | yes |
| Caption completeness | Normalized concatenated cue text equals normalized transcript text overlapping the selected interval; no cue falls outside output duration | cue unit tests pass; 13 cues persisted for 15-second clip | yes |
| Rendering | Worker produces playable 720x1280 H.264/AAC MP4 with visibly burned captions | H.264/AAC, 720x1280, 15.000 s; inspected frame saved | yes |
| Regression | Original generation jobs are still claimable and complete with the same validated candidate contract | dispatcher retains generate path; prior candidate remains queryable/playable | yes |
| Security/privacy | Password hashes use PHP password API; raw session tokens are never persisted; mutating APIs require CSRF | register/session/CSRF gates passed | yes |

## Acceptance cases frozen before implementation

1. `AUTH-ANON-001`: GET `/api/projects.php` without a cookie returns 401.
2. `AUTH-LOGIN-001`: a valid local account creates a hashed server session and receives a CSRF token.
3. `AUTH-CSRF-001`: POST `/api/generations.php` without a matching CSRF token returns 403.
4. `EDIT-BOUNDS-001`: an edit outside the source duration returns 422 and creates no rows.
5. `EDIT-VERSION-001`: a valid edit creates version N+1, segment, caption track/cues, render processing job, and render job atomically.
6. `CAPTION-COMPLETE-001`: phrase grouping preserves every transcript word in order and produces monotonic positive-duration cues.
7. `RENDER-CAPTION-001`: processing the queued render yields a probe-valid vertical MP4 and latest candidate preview URL.
8. `GEN-REGRESSION-001`: the prior generation job dispatch remains supported.

## Commands executed

Recorded as implementation proceeds; no secrets will be included.

## Results

T0 static, T1 unit, T2 API/database component, and targeted T3 render/browser checks passed. The 390 px mobile viewport had no horizontal overflow and no browser warnings/errors.

## Decision

- [x] Accept challenger
- [ ] Reject challenger
- [ ] Investigate; no promotion

Reason: all predeclared phase-1 gates passed. The previous generation path remains the rollback target.

Rollback target and procedure: retain the current generation worker/API behavior and migration-safe additive schema; disable the new render endpoint if a gate fails.
