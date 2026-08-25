# Clip SaaS agent operating rules

These instructions apply to every implementation, test, model, prompt, data, and media-pipeline change in this repository. The detailed procedure is in [docs/AI_TESTING_PLAYBOOK.md](docs/AI_TESTING_PLAYBOOK.md).

## Product specification source of truth

For product feature work, read [docs/product/README.md](docs/product/README.md) and the canonical package it indexes before planning or editing. The retained scope is the 59-feature manifest in `docs/product/feature-manifest.json`; each `Fxx` behavior contract lives under `docs/product/features/`.

- Verify dated baseline statuses against current source and QA evidence; schema, mock UI, or isolated helpers do not prove implementation.
- Follow the dependency order in `docs/product/IMPLEMENTATION_ROADMAP.md` and implement one dependency-complete vertical slice at a time.
- Do not change a feature ID, meaning, exclusion, or acceptance contract without an explicit user decision recorded in `docs/product/DECISION_LOG.md`.
- Update catalog status only when the evidence tier defined in `docs/product/README.md` and `docs/product/QA_ACCEPTANCE_MATRIX.md` has passed.

## Required loop

1. Inspect the current implementation, existing test evidence, and relevant source files before changing anything.
2. State one falsifiable hypothesis for the change. Define the metric or invariant that will prove or disprove it.
3. Add or identify a regression test before implementing a bug fix. For new behavior, define acceptance cases before implementation.
4. Freeze the evaluation input manifest. Do not change the code/model and evaluation set in the same comparison.
5. Record the baseline using the current code, prompt, model revision, dependencies, hardware, and dataset version.
6. Change one meaningful variable at a time when running an experiment.
7. Run the smallest relevant test tier first, then all required promotion gates.
8. Compare quality, failure slices, latency, memory, and cost. A higher average score does not excuse a critical regression.
9. Keep the change only when evidence passes the predeclared gate. Otherwise revert the experiment or document why it was rejected.
10. Save the run evidence under `qa/runs/<run-id>/` using [docs/TEST_RUN_TEMPLATE.md](docs/TEST_RUN_TEMPLATE.md).
11. Turn every confirmed production or evaluation failure into a permanent test fixture when legally and safely possible.

## Non-negotiable rules

- Colab is an interactive experiment runner, not the production API or a permanent worker.
- Notebook success means a clean top-to-bottom run in a fresh runtime with assertions, not “the last cell printed something.”
- Treat model output as untrusted input. Parse it, validate it against a versioned schema, enforce timestamp/media bounds, and fail closed before FFmpeg, storage, database, or shell use.
- Never execute model-generated shell commands, paths, SQL, filter graphs, or URLs directly.
- Never train on the frozen test set. Split by source video and creator, and use time-based holdouts where feedback chronology matters. Do not split neighboring chunks from the same video across train and test.
- Never train on customer media or behavioral data without explicit authorization, documented provenance, retention rules, and a deletion path.
- Do not fine-tune a foundation model until a measured error analysis shows that prompting, retrieval, rules, schemas, or a lightweight ranker cannot solve the dominant failure.
- Pin dependency versions and model revisions for benchmark runs. Record seeds, GPU, CUDA, PyTorch, Transformers, FFmpeg, and prompt/schema versions.
- Run deterministic tests where possible, but do not claim cross-version or cross-hardware bitwise reproducibility for GPU inference.
- Do not promote a model because of a single aggregate metric. Review results by niche, language, duration, media type, creator, and known hard-case slice.
- Human review is required for subjective clip quality, caption readability, reframing, safety, and any new high-impact failure class.
- Preserve a rollback target for every production model, prompt, schema, and renderer version.

## Required test tiers

- **T0 Static:** schemas, formatting, types, dependency/security checks, notebook structure.
- **T1 Unit:** pure timestamp, scoring, parsing, validation, state-transition, and FFmpeg-plan functions.
- **T2 Component:** ASR, taxonomy retrieval, model adapter, storage, queue, and renderer against small deterministic fixtures or fakes.
- **T3 Mini end-to-end:** one tiny synthetic video and a small frozen golden subset.
- **T4 Full offline evaluation:** frozen multi-niche benchmark with quality, slice, latency, memory, and cost reports.
- **T5 Staging:** API authorization, idempotency, retry, cancellation, concurrency, load, chaos, security, and full render inspection.
- **T6 Production:** shadow/canary rollout, telemetry, user-behavior checks, alerting, and rollback.

## Change gates

- Documentation-only changes: validate links, commands, and consistency with the repository.
- Backend/media changes: T0-T3 before merge; affected T4/T5 gates before release.
- Prompt/model/retrieval/ranking changes: T0-T4 plus paired human review for changed outputs.
- Training-data or training-code changes: data validation, leakage/duplication checks, T0-T4, model/data cards, and an explicit promotion decision.
- Deployment changes: T0-T5 and a documented T6 canary/rollback plan.

If the implementation does not yet contain the required harness, build the smallest missing harness before claiming the feature works.
