# Browser evidence

Target: `http://127.0.0.1/takeclipps/#projects`

Runner viewport: 1280×720 at DPR 1.25. The runner ignored requested mobile viewport options, so this report does not claim a mobile-browser screenshot. Existing mobile CSS/PWA/touch-target assertions passed 17/17 in `t0-foundation-regression.txt`, and the new forms use the single-column base layout with desktop expansion only at `min-width` breakpoints.

## Passed interactions

- Created an empty project through the visible form and observed `0 videos · Draft in MariaDB` plus an active empty selected workspace.
- Verified project defaults render at revision 1 for the new empty project.
- Switched to the frozen multi-video QA project and observed two active video cards after the archive acceptance case, each with immutable visible Video ID.
- Selected Video 54 explicitly and observed `A scene silence · Video 54` in the selected exact-video heading.
- Saved a Goal override on only Video 54, observed `Overridden`, then reset it and observed the current project value with `Inherited`.
- Observed the pre-existing Goal override on Video 55 independently.
- Selected both exact videos for batch and confirmed `Generate selected videos` became enabled without relying on display order.
- Renamed and reordered Video 54, confirmed the heading retained Video 54, and restored the frozen display name/order afterward.

## Browser-discovered regression and fix

Before the fix, signing out from one account and signing into the frozen QA account left the previous account's selected project/defaults visible from local storage, even though server APIs correctly denied cross-workspace access.

Regression-first evidence: `regression-red-account-switch.txt`.

Fix: `resetAccountContext()` clears cached project, video, job, batch, and settings state whenever the authenticated `user_id` changes and on sign-out. After reload, the previous project was absent and only the authorized QA projects were visible.

## Screenshots

- `browser-desktop-workspace.png` — projects, empty-project form, and selected project workspace.
- `browser-selected-video.png` — independent cards, immutable IDs, selected identity, and batch choices.
- `browser-setting-states.png` — selected exact Video 54 and inherited values.
- `browser-overridden-state.png` — independent Video 55 override state.

SHA-256 values are recorded by the run report preparation output; screenshots are evidence artifacts, not product assets.

The zero-video browser QA project created by this check was removed afterward using its exact project ID/name/owner guard; `browser-qa-cleanup.txt` records one deleted QA row and zero remaining. No user-created project or video was removed.
