# F40 — Frozen Multi-Niche Evaluation System

- **Domain:** qa
- **Baseline status (2026-08-23):** missing

## Purpose

Provide stable representative evidence for comparing prompts, models, rankers, renderers, and product workflows without moving the test set.

## User workflow

Curate licensed/synthetic corpus → freeze manifest and labels → run champion/challenger → slice metrics and human review → promotion decision and archived evidence.

## Functional rules

- Split by source video and creator; neighboring chunks never cross train/test.
- Cover niche, language, duration, media type, speakers, aspect ratio, audio/visual difficulty, and no-good-clip cases.
- Evaluation inputs do not change in the same comparison as the system variable.
- Customer data requires explicit authorization, provenance, retention, and deletion path.

## AI responsibilities

Models run only as declared versions; human reviewers judge subjective quality with a defined rubric.

## Deterministic responsibilities

Manifest hashing, dataset versioning, runner, metrics, slice reports, resource capture, blinding, and artifact storage are deterministic.

## Dependencies

- Repository testing playbook and legal evaluation inputs

F40 is the bootstrap evidence foundation and therefore has no feature-number
implementation prerequisite. It must still preserve its own frozen-version,
lineage, evidence, reproducibility, and rollback-target requirements.

## Acceptance cases

1. A repeated unchanged run uses the identical manifest.
2. Champion/challenger reports include slice, latency, memory, and cost data.
3. Subjective changes receive paired human review.
4. No training example leaks into the frozen test set.

## Required tests

T0 manifest/schema/leakage checks; runner self-tests; reproducibility within declared limits; periodic audit.

## Non-goals

Training on the evaluation corpus or claiming cross-hardware bitwise GPU reproducibility.
