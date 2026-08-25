# Opening stall regression report

## Reported failure

The first two to five seconds of the result-first Shopify clip appeared to hang during playback.

## Diagnosis

- The source section contains brief low-motion pauses.
- The previous export preserved those pauses and used a long-GOP High-profile encode, making the opening look stalled on some players.
- The previous full export triggered low-motion detections of 0.84 seconds at 1.00 seconds and 0.60 seconds at 3.64 seconds.

## Fix

- Decode the source once and make the three narrative trims in one filter graph.
- Apply a continuous, subtle camera move during each section so source pauses do not look like a frozen render.
- Normalize to constant 25 fps.
- Encode H.264 Main profile with no B-frames, a closed one-second GOP, and a keyframe at 0, 1, 2, 3 seconds, etc.
- Keep the MP4 `moov` atom at the beginning with `faststart`.
- Produce a 1080x1920 master and a 720x1280 mobile/tablet copy.

## Verification

- Both outputs decode completely with FFmpeg: PASS.
- Video and audio both start at 0.000 seconds: PASS.
- Duration is 27.120 seconds: PASS.
- Frame rate is constant 25/1: PASS.
- First seven seconds contain 175 frames and 175 unique frame hashes: PASS.
- Longest identical-frame run is one frame (0.04 seconds): PASS.
- Keyframes are present at 0 through 6 seconds at one-second intervals: PASS.
- Opening contact sheet visually inspected for motion, captions, framing, and transition: PASS.

`freezedetect` can still label low-motion gestures from the original footage, but the exact-frame test confirms there are no duplicated or held frames in the corrected export.

