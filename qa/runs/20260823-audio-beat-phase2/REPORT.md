# takeclipps audio/beat phase 2

- Hypothesis: Uploaded local music can be decoded and analyzed without paid APIs, then mixed under speech with no clipping while no more than three visual accents per ten seconds are aligned to strong detected beats.
- Frozen cases: synthetic 120 BPM clicks; one 15-second source edit; one uploaded local audio asset.
- Gates declared before implementation:
  - Beat estimator returns 115–125 BPM on the 120 BPM fixture and monotonic beats.
  - Music asset authorization prevents cross-workspace use.
  - Edit save stores the selected music independently of the immutable edit version.
  - Render output remains 720×1280 H.264/AAC and exactly matches edit duration ±100 ms.
  - Selected accent count is `<= ceil(duration_seconds / 10 * 3)` and each applied event references a detected beat.
  - Speech-protection render uses side-chain ducking; the mixed output peak does not exceed 0 dBFS.
  - No external/paid service or network call is required.

Results: the frozen click track measured 120.240 BPM with 29 beats and 0.96667 confidence. High intensity selected five accents for 15 seconds. The mixed render is H.264/AAC, 720×1280, exactly 15.000 seconds; measured peak is -0.1 dBFS.

Decision: accepted. Rollback target is the phase-1 caption renderer; music is omitted when no authorized asset is selected.
