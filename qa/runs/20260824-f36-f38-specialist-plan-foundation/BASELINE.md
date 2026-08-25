# Baseline

- F48 independently reverified from current source and saved evidence: its T0,
  T1, T2, clean-schema, T3, checksum, rollback, and browser checks pass.
- F37 core, F40, F41, F45, and F58 have implemented T0-T3 evidence; focused
  current-source static gates pass before this slice.
- F36 has no EditPlan schema, service, persistence, API, confirmation,
  idempotent execution, or application-owned compiler.
- F38 has useful individual worker functions, but lacks a complete typed stage
  contract registry, per-stage persisted lineage, exact cache authority,
  declared optional/required failure policy, and mini-pipeline evidence.
- The existing worker has real ffprobe/FFmpeg, Faster-Whisper, OpenCV, Qwen,
  ranking, rendering, and F58 paths. Those are preserved and wrapped rather than
  represented by an unrelated mock-only subsystem.
