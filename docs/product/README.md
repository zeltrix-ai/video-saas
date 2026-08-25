# takeclipps product specification

This directory is the canonical product contract for takeclipps. It converts the approved 59-feature discussion into implementation-ready requirements that do not depend on chat history.

## Authority order

When sources disagree, use this order:

1. `AGENTS.md` for repository-wide safety, testing, and promotion rules.
2. Explicit current user instructions.
3. `docs/product/DECISION_LOG.md` for approved product decisions.
4. Individual files under `docs/product/features/` for feature behavior.
5. `docs/product/FEATURE_CATALOG.md` for identity, ownership, phase, and baseline status.
6. `docs/product/SYSTEM_ARCHITECTURE.md` and `docs/product/USER_WORKFLOWS.md` for shared contracts.
7. Existing source code, which is evidence of current behavior rather than authority for missing product requirements.

## Package map

- [Product vision](PRODUCT_VISION.md)
- [Feature catalog](FEATURE_CATALOG.md)
- [User workflows](USER_WORKFLOWS.md)
- [System architecture](SYSTEM_ARCHITECTURE.md)
- [Feedback and learning contract](FEEDBACK_AND_LEARNING_CONTRACT.md)
- [Implementation roadmap](IMPLEMENTATION_ROADMAP.md)
- [QA acceptance matrix](QA_ACCEPTANCE_MATRIX.md)
- [Decision log](DECISION_LOG.md)
- [Baseline implementation audit](BASELINE_IMPLEMENTATION_AUDIT.md)
- [Implementation chat prompt](IMPLEMENTATION_CHAT_PROMPT.md)
- [Feature specification template](FEATURE_SPEC_TEMPLATE.md)
- [Machine-readable feature manifest](feature-manifest.json)
- [Individual feature specifications](features/)

## Status vocabulary

- `missing`: no working end-to-end behavior exists.
- `partial`: some UI, API, schema, worker, or test support exists, but one or more acceptance cases are missing.
- `implemented`: all functional acceptance cases pass at the required T0-T3 gates.
- `evaluated`: required T4 human and offline quality gates pass.
- `production-ready`: affected T5 gates and a T6 canary/rollback plan pass.

Database tables, mock UI, prompts, or isolated helpers never prove implementation by themselves.

## How an implementation agent must use this package

1. Read `AGENTS.md`, this file, the catalog, decisions, baseline audit, architecture, roadmap, and QA matrix.
2. Inspect source and saved QA evidence before trusting a baseline status.
3. Select one approved dependency-complete vertical slice.
4. Read every feature specification in that slice plus the specifications named in its Dependencies section.
5. State a falsifiable hypothesis and predeclare acceptance cases before editing.
6. Follow the required test tiers and save evidence under `qa/runs/<run-id>/`.
7. Update catalog status only when evidence satisfies the status definition.

Do not implement all 59 features in a single change.
