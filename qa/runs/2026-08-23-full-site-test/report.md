# takeclipps full-site regression report

Date: 2026-08-23

## Outcome

The complete browser-demo workflow was exercised from video selection through candidate results, editor controls, personalization, and settings. Reproducible frontend defects were fixed and the affected paths were rerun.

The current app is still a frontend demonstration: it does not transmit the selected video to PHP, run AI analysis, cut media with FFmpeg, or return a real rendered clip. Those require the XAMPP/PHP/MySQL queue and Python AI/video workers to be connected.

## Bugs found and fixed

| Bug | Fix | Regression result |
|---|---|---|
| Project search set `hidden` but CSS forced rows to remain visible | Added an authoritative `[hidden]` rule | Non-matching rows now compute to `display:none` |
| Project status filter had no behavior | Added combined query/status filtering for Ready, In progress, and Exported | Ready and In-progress cases passed |
| 320px viewport overflowed by 15px | Removed the document minimum-width constraint | 320px now has zero horizontal overflow |
| Editor preview play button did nothing | Added play/pause state, labels, icon swap, timeline motion, and feedback | Play and pause states passed |
| Analysis Details only showed a placeholder toast | Added an accessible expandable analysis panel | Expanded state and content passed |
| Editor Back and Export controls were under 44px | Raised both to 44px minimum | No visible editor targets under 44px |
| Upload zone was not reliably keyboard reachable | Added a real focusable Browse files button and missing-source focus | Keyboard/file chooser and focus cases passed |
| Empty/invalid link could be “added” | Added required URL validity checks | Missing, invalid, and valid link cases passed |
| File selection did not validate media type | Added video MIME validation and clearer status | Valid MP4 case passed |
| Caption-default and language settings reset after reload | Stored and restored both preferences | Bengali/disabled-caption reload case passed |
| Learning/account exports were only placeholder messages | Generate named JSON Blob download links with current demo data | Filename and Blob payload link verified; see test-harness note below |
| Cache-first shell could show an old brand/build until a second reload | Changed online static assets to network-first with offline cache fallback and explicit update checks | Fresh `takeclipps` title/brand loaded |
| PWA lacked explicit raster install icons | Added 192px and 512px PNG icons | Manifest and file checks passed |
| Python preview exposed PHP source as static text | Replaced it with a preview server that blocks `/api/`, `.php`, and hidden paths | App returns 200; PHP/API paths return 404 |

## Feature tests

- Upload via a real 2-second MP4 fixture: passed.
- Missing source, invalid URL, valid URL, Simple/Advanced mode, goal/platform/duration/niche/instructions: passed.
- Submit to ranked results and render four candidates: passed as a demo simulation.
- Details, like/unlike, ranking reason, editor routing: passed.
- Captions, hook, audio, beat-sync, style panels and their controls: passed.
- Preview play/pause and export-queue feedback: passed.
- Training consent, preference reset, reduce motion, caption default, language, privacy routing: passed.
- Learning/account export elements generate `blob:` links with the expected JSON filenames. The in-app test harness did not emit its normal download event for Blob URLs, so final download delivery should also be checked once in the user's Chrome/tablet browser.
- Navigation, accessible names, focus behavior, and browser console: passed; zero console errors in the final tested paths.

## Responsive matrix

| Width | Navigation | Horizontal overflow |
|---:|---|---:|
| 320 | Mobile bottom navigation | 0 |
| 360 | Mobile bottom navigation | 0 |
| 768 | Mobile/tablet navigation | 0 |
| 959 | Mobile/tablet navigation | 0 |
| 960 | Desktop sidebar | 0 |
| 1024 | Desktop sidebar | 0 |
| 1440 | Desktop sidebar | 0 |

Editor-specific regression passed at 320px and 960px with zero overflow; the 960px inspector remained 360px wide.

## Static and server checks

- JavaScript syntax: passed.
- Python preview server syntax: passed.
- MySQL schema: 86 tables and all 151 foreign-key targets valid.
- PWA manifest: valid; 192px and 512px icons exist.
- Service worker: API bypass, no API pre-cache, network-first online assets, offline fallback.
- LAN preview: `http://192.168.68.105:4173/index.html` returned 200 with the takeclipps brand.
- Static-preview API/PHP request: blocked with 404.

## Not testable yet

- PHP runtime/API execution and live MySQL transactions: XAMPP/PHP/MySQL are not installed.
- Real upload storage, queue worker, Qwen/Whisper analysis, clip ranking against the uploaded video, FFmpeg rendering, and final MP4 download: not connected.
- Authentication, OAuth publishing, social scheduling, collaboration, and production deletion workflows: schema/API contracts exist but the production services are not implemented.
