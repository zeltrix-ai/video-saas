# Baseline

Date: 2026-08-24 Asia/Dhaka.

- F41 locked source/evidence hashes match the accepted run. Its unit/component
  checks pass; the fresh re-verification initially lacked this run's rollback
  declaration and is rerun after that artifact is added.
- F58 source/evidence hashes match; focused T1/T2 checks pass and its fresh T3
  reliability workflow passes 16/16.
- F37 core static checks pass 26/26 and the fresh exact-video T3 workflow passes
  27/27. Publication context remains unavailable and F37 remains Partial.
- `edit_versions` currently stores a parent, version number, creator, summary,
  duration, and timestamp. The editor always chooses the latest row; it has no
  current-version pointer, expected-parent requirement, immutable full state,
  source taxonomy, exact frozen context, autosave-draft store, restore/undo API,
  or user-facing history.
- The existing public POST can silently serialize concurrent submissions by
  appending both, rather than rejecting a stale parent.

This baseline disproves F45 completion before the slice.
