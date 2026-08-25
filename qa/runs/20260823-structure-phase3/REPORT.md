# takeclipps scene/audio/boundary phase 3

- Hypothesis: Local FFmpeg scene and silence analysis can move proposed boundaries to a nearby natural cut (within 800 ms) without violating media bounds or the requested duration contract.
- Frozen cases: synthetic two-scene video with a silence boundary; candidate starting/ending near that boundary; no-audio video.
- Gates: monotonic shot intervals cover the media; silence events stay in bounds; refinement never moves a boundary more than 800 ms; output remains positive and in bounds; analysis rows retain provenance through `analysis_run_id`.
- Results: the frozen fixture produced shots 0–2000 ms and 2000–4000 ms plus silence 1800–2200 ms. Boundary unit gates pass. On the real speaker clip, OpenCV persisted 12 face keyframes with mean center (0.5081, 0.3774); the resulting frame was visually inspected and the speaker remained centered.
- Decision: accepted for local phase-3 use. Center crop remains the fallback when no face is detected.
