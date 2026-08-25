# Fresh implementation chat prompt

Copy the prompt below into a fresh implementation chat that has access to this repository.

```text
You are implementing the takeclipps product in E:\Clip SAAS.

The product is a controllable, campaign-aware AI clipping platform. The canonical requirements are stored in docs/product/ and do not depend on prior chat history.

Before changing code:

1. Read AGENTS.md completely.
2. Read docs/AI_TESTING_PLAYBOOK.md.
3. Read docs/product/README.md, PRODUCT_VISION.md, FEATURE_CATALOG.md, BASELINE_IMPLEMENTATION_AUDIT.md, USER_WORKFLOWS.md, SYSTEM_ARCHITECTURE.md, IMPLEMENTATION_ROADMAP.md, QA_ACCEPTANCE_MATRIX.md, and DECISION_LOG.md.
4. Inspect the current application, schema, migrations, APIs, worker, renderer, tests, and saved QA evidence.
5. Treat individual docs/product/features/Fxx-*.md files as the canonical behavior contracts.
6. Treat current catalog status as a dated baseline that must be verified from source; schema, mock UI, or helper functions alone do not prove implementation.
7. Do not implement all 59 features in one change.

First produce an evidence-backed coverage audit and identify the smallest dependency-complete vertical slice from IMPLEMENTATION_ROADMAP.md. For that slice, state one falsifiable hypothesis, freeze its evaluation inputs, record the baseline, and predeclare acceptance cases and test gates before editing.

Mandatory architecture:

- Every operation is scoped to server-validated workspace_id, project_id, video_id, and applicable clip/edit identifiers.
- Qwen proposes schema-valid plans; it never directly executes SQL, shell, paths, URLs, FFmpeg arguments, or filter graphs.
- Deterministic tools execute allowlisted actions after authorization, bounds, lock, policy, version, and compatibility validation.
- Project/video context, transcripts, Video Maps, guidelines, creative libraries, edits, renders, and QA results are versioned.
- Must/Prefer/Avoid/Never and user locks retain their defined semantics.
- Requested clip count is a ceiling. No qualifying clip is a valid result.
- Manual and chat controls operate on the same state and approved creative library.
- Every edit is reversible and produces a change receipt.
- No output becomes Ready before required ClipGuard gates pass.
- Automatic repair is typed and bounded; uncertainty routes to human review.
- Product, clip, and review feedback follows FEEDBACK_AND_LEARNING_CONTRACT.md:
  immediate effects are scoped preferences, while shared changes require
  consent, provenance, human curation, frozen evaluation, promotion gates, and
  rollback; raw feedback never triggers automatic online training.
- Follow AGENTS.md test tiers and save run evidence under qa/runs/<run-id>/.

Start with the roadmap’s first unfinished dependency-complete slice. Continue through implementation and proportionate verification, but do not claim a feature implemented, evaluated, or production-ready unless its documented status gate is satisfied. Report changed files, evidence, remaining risks, and the next dependency-complete slice.
```

## Prompt for one explicitly selected feature

```text
Implement Fxx from docs/product/features/ after reading its dependencies and the shared product contracts. Verify its baseline status from source. Before editing, state the falsifiable hypothesis, frozen inputs, baseline, acceptance cases, test tiers, and rollback target. Implement the smallest complete vertical slice, run the required gates, save qa/runs evidence, and update the catalog status only if the documented gate is satisfied.
```
