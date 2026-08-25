# takeclipps exhaustive local-app audit

Run: `20260823-full-app-audit`  
Date: 2026-08-23 (Asia/Dhaka)  
Target: `http://127.0.0.1/takeclipps/`

## Outcome

The live application is substantially connected, but it is **not correct enough to call every workflow fully working**.

- UI navigation, upload, project creation, queueing, results, editor controls, music upload, beat sync, comments, approvals, notifications, consent, preferences, exports, responsive layouts, and sign-out were exercised.
- The complete PHP -> MariaDB -> Python worker -> Whisper/no-speech handling -> candidate validation/ranking -> FFmpeg path succeeded on the frozen four-second fixture.
- The real Ollama/Qwen connection also passed against the existing transcript-backed Shopify source and returned a schema-valid, grounded candidate.
- The edited-render path succeeded with stored music, a 120.240 BPM analysis, 29 beat events, a bounded high-intensity beat-sync plan, speech/caption protection flags, and a decodable vertical MP4.
- API audit: **71 of 72** assertions passed.
- Unit/component tests: **23 of 23** passed.
- PHP lint: **28 of 28** files passed.
- Database integrity: **90 tables**, **156 foreign keys**, **0 orphans**, **0 invalid password/session hashes**, and **29 of 29** referenced media files present.
- Responsive matrix: 320, 360, 768, 959, 960, 1024, and 1440 CSS pixels all had zero horizontal overflow.

The release gate fails because of one authorization-contract defect, one local-session routing defect, and two important caption-quality defects.

## Confirmed defects

### 1. Candidate endpoint does not reject a cross-user project ID

`GET /api/candidates.php?project_id=<another-user-project>` returns HTTP `200` with an empty list. It does not disclose the other user's candidates, but it fails the app's object-authorization contract; sibling object routes return `404` or `403`.

Expected: authorize the project before the candidate query and return `404` for an inaccessible project.  
Evidence: `api-results.json`, assertion `candidates.cross_user`.

### 2. Local auto-session can leave an authenticated user on the sign-in screen

After sign-out and reload with `CLIP_LOCAL_MODE=true`, `/auth/session.php` creates the local session and the profile/projects load, but `initializeLiveSession()` does not route away from `#auth`. The user sees the sign-in screen while already authenticated.

Expected: when session initialization succeeds and the current route is `auth`, navigate to `home`.

### 3. Caption text is materially wrong in the real spoken clip

The latest 15-second project-3 render stores 13 cues, but later cues include ASR errors such as `with drugs`, `with air`, and `to Dallas a date`. The test proves cue persistence and burn-in, but human QA rejects the transcription quality.

Expected: use stronger ASR/alignment for production, flag low-confidence words, and allow cue text/timing correction before render. The current editor only changes phrase size and on/off state.

### 4. New captions collide with graphics already burned into the source

The source contains large animated on-screen text (`People are making thousands`, `$500/DAY`). takeclipps adds a second caption layer at the same lower-screen area. The result is crowded and sometimes visually cut/overlapped on the vertical crop.

Expected: detect occupied text regions/source captions, offer automatic caption suppression, and choose a safe alternate vertical placement.  
Evidence: `artifacts/caption-contact-sheet.jpg` compared with `artifacts/source-01.jpg` and `artifacts/source-13.jpg`.

## Browser-specific blocked case

The account-deletion UI uses `window.prompt()`. The in-app audit browser does not support native prompt dialogs and logged one error, so only the safe API boundary was tested: invalid confirmation returned `422`, and no valid deletion request or erasure was executed. A first-party accessible modal would remove this browser/testability limitation and improve mobile UX.

## Live pipeline evidence

### Frozen mini E2E

- UI generation: `scene-silence.mp4` reached the Results view with a real preview.
- API generation: project `10`, candidate `9`, processing job `17`, status `succeeded`, stage `complete`, progress `100`.
- Edit render: processing job `18`, output asset `29`, status `succeeded`.
- Output: H.264 + AAC, 720×1280, 30 FPS, 3.000 seconds, 32,229 bytes; complete decode returned exit code 0.
- Static-frame detection on the tiny output is expected because the frozen input is deliberately a red/blue static-scene fixture; the contact sheet confirms the source scene change rendered correctly.

### Qwen model connection

- Basic Ollama response assertion: `LOCAL_QWEN_OK` passed.
- Transcript-backed Shopify test returned and validated the grounded hook: `People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores`.
- The frozen four-second fixture contains no speech, so the worker correctly used its no-speech visual fallback instead of inventing transcript claims.

## UI controls exercised

- Desktop and mobile navigation, both brands, profile chip, home actions, continue cards, project rows, back controls, and skip link.
- Empty-create validation, invalid text file, valid video file, Simple/Advanced modes, every Goal/Platform/Length/Niche option, energy slider, direction field, and both advanced switches.
- Project search for match/no-match and every status filter.
- Results Details open/close, real candidate video, like/unlike persistence, ranking explanation, and editor entry.
- Editor play/pause; Captions, Hook, Audio, Style, and Review tabs; caption phrase size/on-off; hook editing; music file/select/mix/strength/ducking; boundaries; face reframe; render; and empty-comment behavior.
- Disposable API comment create/list/resolve, approval request/decision, notifications list/read, consent grant, feedback/provenance/training-example creation, preference reset, account/learning JSON preparation, and deletion rejection boundary.
- Settings switches, all four language choices, privacy routing, account export, sign-out, and login/register mode switching.

The browser music-upload automation itself did not return normally, but the visible application reached the authoritative success state: the stored track was selected, mix was 35%, beat strength was High, speech protection was enabled, and the subsequent render succeeded. This is recorded as a harness stall, not an app failure.

## Product gaps confirmed, not misreported as passing

- Secure YouTube/cloud-link import remains disabled.
- External OAuth, publishing, and social scheduling adapters are absent.
- The feedback/provenance/training-example loop stores eligible data, but no shared ClipRank train/evaluate/promote worker exists.
- Final account-erasure processing and retention-audit completion are absent.
- Many normalized tables support planned features and passed referential-integrity checks, but a schema check is not proof that every dormant product workflow exists.

## Test-data note

The run created clearly named disposable `qa-*` users, `API draft ...` / `API pipeline ...` projects, comments, approvals, notifications, consent rows, feedback/training examples, media assets, and renders. Existing user data was not deleted or overwritten. These records were preserved as reproducible audit evidence; no cleanup was performed.

## Promotion decision

**Reject “everything is working” / do not call production-ready.**

Recommended fix order:

1. Enforce project authorization in `candidates.php`.
2. Fix authenticated `#auth` routing in local mode.
3. Add caption-confidence/correction workflow and improve ASR for real speech.
4. Add OCR/occupied-region caption placement or source-caption suppression.
5. Replace native deletion prompt with an accessible in-app confirmation modal.
6. Implement and separately test the four declared product gaps.

After fixes, rerun the frozen manifest and require 72/72 API assertions, zero unexplained browser errors, and a paired human caption/reframe review.
