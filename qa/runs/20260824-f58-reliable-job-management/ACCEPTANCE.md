# F58 frozen acceptance contract

1. Two concurrent claimers cannot both acquire the same queued job.
2. Every supported job claim has an opaque lease, worker identity, heartbeat,
   timeout, bounded attempt count, and immutable attempt/event audit.
3. Stage changes are allowlisted, lease guarded, monotonic, and checkpointed;
   stale workers fail closed.
4. An expired retry-safe lease schedules deterministic bounded backoff and the
   next worker resumes safely from server-owned context/checkpoint data.
5. Exhausted retry-safe work routes to `dead_lettered`; non-retryable work
   routes to a typed failure or `needs_review` without invented success.
6. Duplicate generation request IDs return the same operation and never create
   a second generation run.
7. Authorized project editors may cancel or retry where policy permits;
   viewers and users outside the workspace cannot mutate or discover jobs.
8. Queued cancellation is immediately terminal. Running cancellation is
   cooperative, and a cancelled or cancel-requested job cannot commit render,
   generation, guideline, or publication side effects.
9. Refresh/reconnect returns the exact authoritative project, video,
   guideline, request, attempt, stage, progress, checkpoint, lease health,
   typed error, and available actions.
10. F01-F04, F12, F37's verified context subset, F40, and F41 retain their
    required T0-T3 behavior.

Required local promotion gates: zero failures and zero skipped required checks
at T0, T1, T2, and T3. T5 staging load/chaos and T6 canary execution are not
available and cannot be claimed.
