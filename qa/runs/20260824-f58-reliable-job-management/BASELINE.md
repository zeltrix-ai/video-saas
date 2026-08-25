# F58 pre-implementation baseline

- F41 was independently reverified from current source and evidence before selection.
- F58 dependency F41 is implemented at T0-T3; F58 itself is Partial.
- Only guideline extraction has leases and limited expired-lease recovery.
- Generate and render claims have no leases or heartbeats.
- Stage/progress writes are not guarded by the active lease.
- There is no cancellation or manual retry API, checkpoint/resume contract,
  retry backoff, review/dead-letter routing, attempt/event audit, or declared
  per-stage resource policy.
- The UI persists an active job ID and reconnects by GET, but has no safe
  cancel/retry controls and recognizes only succeeded/failed/cancelled.

Rollback database image: `baseline/clip_saas-pre-f58.sql` SHA-256
`F1DDDCC9A735F13807DBA77E2206D49E3D943869910CE52C49CB478FECC4F3FE`.
