# takeclipps repository-backed product specification package

## Outcome

Accepted as a documentation-only product-contract change. The repository now contains a canonical 59-feature package that a fresh implementation chat can use without access to the originating discussion.

## Hypothesis and result

Hypothesis: a linked catalog plus one complete specification per retained feature, shared workflows, architecture, roadmap, QA gates, decisions, baseline evidence, and a fresh-chat prompt will make the product intent independently retrievable and machine-checkable.

Result: passed all predeclared invariants. The validator found 59 unique IDs, 59 specification files, all required sections, matching titles/domains/statuses/phases, complete catalog and roadmap coverage, resolving local links, known feature references, and no excluded idea in the manifest.

## Frozen scope

- Retained manifest: F01-F59.
- Explicit exclusions: cross-project content search, advanced import sources, rights/safety asset provenance, public API/webhooks, and privacy/retention controls.
- No application, database, model, prompt, renderer, or evaluation-fixture behavior changed.

## Baseline

`docs/product/` did not exist. Existing documentation covered the database architecture, local stack, and AI testing procedure but did not preserve the approved feature discussion or define feature-level acceptance contracts.

The current application remains a tested local MVP vertical slice. Baseline catalog statuses deliberately classify dormant or incomplete behavior as `partial` or `missing`; no feature was promoted by this documentation run.

## Artifacts

- `docs/product/README.md`: authority, navigation, and status definitions.
- `docs/product/PRODUCT_VISION.md`: positioning, principles, outcomes, exclusions, and non-goals.
- `docs/product/FEATURE_CATALOG.md`: all 59 IDs, links, domains, phases, statuses, and evidence summaries.
- `docs/product/feature-manifest.json`: machine-readable canonical manifest.
- `docs/product/features/F01-*.md` through `F59-*.md`: individual behavior contracts.
- `docs/product/USER_WORKFLOWS.md`: combined end-to-end workflows.
- `docs/product/SYSTEM_ARCHITECTURE.md`: model/tool boundaries, context, plans, validation, jobs, QA, and versioning.
- `docs/product/IMPLEMENTATION_ROADMAP.md`: dependency-ordered phases with every feature exactly once.
- `docs/product/QA_ACCEPTANCE_MATRIX.md`: invariants, test evidence, metrics, and failure fixtures.
- `docs/product/DECISION_LOG.md`: retained decisions and explicit exclusions.
- `docs/product/BASELINE_IMPLEMENTATION_AUDIT.md`: current source/QA evidence and material gaps.
- `docs/product/IMPLEMENTATION_CHAT_PROMPT.md`: ready-to-copy handoff prompts.
- `docs/product/FEATURE_SPEC_TEMPLATE.md`: required format for future feature contracts.
- `scripts/validate_product_specs.ps1`: repeatable integrity validator.
- `AGENTS.md`: pointer requiring future product agents to read the canonical package.

## Validation

Command:

```powershell
& .\scripts\validate_product_specs.ps1
```

Result: exit code 0. Exact output is saved in `validation.txt`.

## Decision

Keep the package. It meets the documentation-only change gate: links, feature identity, required sections, manifest/catalog/roadmap consistency, exclusions, and repository-agent discoverability were validated.

## Important limitation

This package defines what to build; it does not claim the 59 features are implemented. Future changes must verify the dated baseline against current source, implement one dependency-complete vertical slice, and satisfy the status/evidence gates before updating the catalog.

## Rollback target

The prior repository documentation state is the rollback target: remove the `docs/product/` package, `scripts/validate_product_specs.ps1`, this QA run, and the “Product specification source of truth” section in `AGENTS.md`. No runtime rollback is needed because runtime behavior did not change.
