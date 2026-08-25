# Product specification package acceptance contract

## Hypothesis

If the complete product discussion is converted into a canonical, linked, repository-backed specification package, then a fresh implementation agent can identify the intended behavior, dependencies, implementation boundary, acceptance cases, and test obligations for every retained feature without access to the originating chat.

## Frozen inputs

- The retained feature manifest is exactly `F01` through `F59`.
- The five explicitly rejected additions are not product features: cross-project content search, advanced import sources, rights/safety asset provenance, public API/webhooks, and privacy/retention controls.
- Existing repository evidence is frozen at the start of this documentation run on 2026-08-23.
- Existing source code, database migrations, model prompts, render behavior, and evaluation fixtures are not modified by this documentation run.

## Acceptance invariants

1. Exactly 59 feature specifications exist, with IDs `F01` through `F59` and no gaps or duplicates.
2. Every catalog entry links to an existing specification.
3. Every feature specification contains: Purpose, User workflow, Functional rules, AI responsibilities, Deterministic responsibilities, Dependencies, Acceptance cases, Required tests, and Non-goals.
4. The package defines product vision, scope, workflows, system architecture, roadmap, QA gates, decisions, and a fresh-chat implementation prompt.
5. Baseline implementation status distinguishes `partial` from `implemented`; dormant schema is never treated as a working feature.
6. Documentation contains no broken relative Markdown links.
7. The roadmap includes every retained feature exactly once in a dependency-aware delivery phase.
8. The package is consistent with `AGENTS.md` and `docs/AI_TESTING_PLAYBOOK.md`.

## Promotion gate

Accept only when the documentation validator exits successfully with zero missing IDs, duplicate IDs, missing required sections, broken links, unknown feature references, or roadmap coverage errors.
