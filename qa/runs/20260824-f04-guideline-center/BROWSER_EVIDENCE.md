# Browser evidence

Target: `http://127.0.0.1/takeclipps/#projects`  
Surface: in-app Browser, authenticated local QA workspace.

## Mobile workflow

- Viewport: 390x844.
- Guideline Center appears inside the selected project with file and paste inputs.
- Pasted synthetic text created Version 1 in `queued`, refreshed to `draft` after the worker, and changed to `current` only after the explicit **Make current source** action.
- The exact source and extracted SHA-256 values were visible.
- Text containing `<script>not executable</script>` remained text; `.guideline-version-card script` count was 0.
- Document width stayed within the viewport and the minimum F04 button height was 44 px.
- Evidence: `mobile-guideline-center-viewport.png`.

## Desktop workflow

- Viewport evidence: 1280x720.
- No horizontal overflow.
- File and pasted-text intake render as two columns.
- The same Version 1 and `Current source · v1` identity were visible.
- Evidence: `desktop-guideline-center-viewport.png`.

Browser console result: zero warnings and zero errors.

The larger `mobile-guideline-center.png` and `desktop-guideline-center.png` are full-page capture artifacts retained for traceability; the viewport images are the authoritative visual evidence because fixed/sticky elements can repeat during full-page stitching.
