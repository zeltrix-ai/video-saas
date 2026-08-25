# Web foundation QA report

Date: 2026-08-23

## Automated structure checks

- JavaScript syntax: passed for `assets/app.js` and `service-worker.js` with Node 24.13.0.
- Schema: 86 tables discovered.
- Foreign keys: all 151 references target a table defined by the schema.
- Training gates: consent, provenance, examples, datasets, evaluation, promotion, and rollback linkage detected.
- PWA: manifest parses as JSON; app-shell cache exists; `/api/` and `/uploads/` are excluded from service-worker handling.

Command:

```powershell
& 'E:\My AI AUtomation Agency\oTTodev\node.exe' tests\web\validate-foundation.mjs
```

Result: all foundation checks passed.

## Browser checks

Tested through a local HTTP server in a Chromium-based in-app browser.

| Case | Result |
|---|---|
| 360 × 800 dashboard | Passed; mobile bottom navigation visible, desktop sidebar hidden, zero horizontal overflow |
| 360 × 800 create flow | Passed; Advanced settings open, URL accepted, project created, results shown |
| 360 × 800 results | Passed; four explainable candidates rendered, like action persisted |
| 360 × 800 editor | Passed; captions/audio/style tabs work, beat-sync controls reachable, zero horizontal overflow |
| 360 × 800 projects/learning/settings | Passed; correct active view, bottom navigation retained, zero horizontal overflow |
| 1440 × 900 dashboard | Passed; three-column continuation layout and desktop sidebar shown, zero horizontal overflow |
| 1440 × 900 editor | Passed; preview/timeline and editing inspector use separate columns, zero horizontal overflow |
| Learning consent | Passed; state persists and explicitly states that private source video remains excluded |
| Browser console | Passed; no application errors during the tested flows |

## Runtime boundary

PHP and MySQL are not installed or discoverable on PATH on this PC, so PHP syntax execution and live MySQL migrations could not honestly be claimed. Static client behavior and SQL relationship integrity were checked. The XAMPP instructions in `web/README.md` describe the remaining runtime connection step.
