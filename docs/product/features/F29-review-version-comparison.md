# F29 — Review and Version Comparison

- **Domain:** review
- **Baseline status (2026-08-23):** partial

## Purpose

Let users compare candidate/edit versions and make an informed selection without losing history.

## User workflow

Open review → choose two or more versions → synchronized preview and change summary → comment/approve/reject/select winner → restore if needed.

## Functional rules

- Comparison identifies exact edit, render, guideline, template, model, and QA versions.
- Playback can synchronize at common source time where meaningful.
- Selecting a winner never deletes alternatives.
- Stale approval is invalidated when the underlying version changes.

## AI responsibilities

AI may summarize meaningful differences and predicted tradeoffs without declaring subjective preference as fact.

## Deterministic responsibilities

Version retrieval, synchronized playback, diff data, approval state, permissions, and restoration are deterministic.

## Dependencies

- F45
- F46

## Acceptance cases

1. Before/after versions play and show an accurate diff.
2. Approval attaches to one immutable version.
3. Editing an approved version creates a new unapproved version.
4. Restoring an older version is reversible.

## Required tests

T1 version/approval state; T2 authorization; T3 compare/comment/approve/restore; mobile checks with F59.

## Non-goals

Deleting history to simplify the interface.
