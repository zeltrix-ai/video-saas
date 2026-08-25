# Browser evidence

Date: 2026-08-23 (Asia/Dhaka)  
Application: `http://127.0.0.1/takeclipps/`  
Browser: authenticated in-app Chromium session

## Desktop — 1440 × 900

- Project manager rendered without horizontal overflow (`scrollWidth=1425`, viewport `1440`).
- Desktop side navigation was visible and mobile bottom navigation was hidden.
- Opening a project displayed its exact video manager; one video card was selected and the selected card exposed a stable `Video ID` label.
- Changing an existing video's quantity from 3 to 5 immediately displayed: “More clips can lower the quality threshold. takeclipps may still return fewer than requested.”
- Changing the quantity from 5 back to 3 removed the warning.
- The create workflow exposed the same warning when `Up to 5` was selected.
- The browser error log was empty.

## Mobile — 390 × 844

- Create and project-manager routes rendered without horizontal overflow (`scrollWidth=375`, viewport `390`).
- Desktop side navigation was hidden and the mobile bottom navigation was visible.
- Project-video controls remained inside the viewport; the narrowest measured interactive control height was 44 px.
- The exact selected `Video ID` remained visible.
- The quantity warning remained visible at `Up to 5`.
- The browser error log was empty.

## New-video default regression

The browser selected `Up to 5`, returned to Projects, then used **Add video** on an existing project. The destination form reported:

- route `#create`
- context label `Add video to T3 synthetic upload`
- clip count `3`
- empty file input
- hidden quality warning

No file was submitted during this UI-only check. The live API/worker upload path is covered separately by the T3 integration evidence.

## Processing context

The processing view now renders the selected video name/ID and processing job ID from the server-returned job envelope. Static regression evidence is in `t0-video-context-final.txt`; API polling rejects a job whose returned `video_id` differs from the expected selection.
