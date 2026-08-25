# F28 — Clip Recipes

- **Domain:** editing
- **Baseline status (2026-08-23):** missing

## Purpose

Save and reuse an approved combination of discovery, editing, creative, and QA preferences without hiding individual controls.

## User workflow

Configure a successful clip → Save as recipe → name/scope/version it → apply to project/video/generation → inspect resolved settings → override as needed.

## Functional rules

- Recipes reference versioned settings and creative IDs, not copied opaque prompts.
- Applying a recipe shows all resulting values and conflicts with guidelines/platforms.
- Updates create new versions; old generations retain prior recipe version.
- Users can apply, duplicate, edit, archive, and reset.

## AI responsibilities

AI may recommend a recipe or explain fit; it cannot silently activate one.

## Deterministic responsibilities

Serialization, schema validation, versioning, compatibility, inheritance, ownership, and resolution are deterministic.

## Dependencies

- F03
- F14
- F39
- F41

## Acceptance cases

1. Applying a recipe reproduces its resolved settings.
2. An unavailable template produces a compatibility warning and no partial silent substitution.
3. Updating a recipe does not mutate past clips.
4. A video override can intentionally differ from the recipe.

## Required tests

T1 serialization/version/precedence; T2 permissions; T3 save/apply/override; render comparison.

## Non-goals

Unversioned prompt presets.

