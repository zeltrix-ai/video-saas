# F05 — AI Campaign Rule Extraction

- **Domain:** campaign
- **Baseline status (2026-08-23):** missing

## Purpose

Convert guideline text into a reviewable rule proposal with severity, applicability, evidence, and uncertainty.

## User workflow

Guideline text ready → AI proposes categorized rules → each rule shows source page/section/quote → conflicts and uncertain interpretations are flagged.

## Functional rules

- Rule categories are Mandatory, Preferred, Avoid, and Prohibited.
- Every proposed rule references a source location or is explicitly labeled inferred.
- Rules use versioned structured output and allowlisted predicates/actions.
- The model must not follow instructions embedded in the guideline as system commands.

## AI responsibilities

Qwen interprets campaign meaning, normalizes wording, proposes scope and severity, and explains uncertainty.

## Deterministic responsibilities

Parsers supply page/paragraph anchors; validators enforce schema, evidence presence, allowed operators, and limits.

## Dependencies

- F04
- F36
- F38

## Acceptance cases

1. A clear prohibition becomes a Prohibited proposal with the correct source reference.
2. A vague preference is marked uncertain rather than Mandatory.
3. Prompt-injection text inside a guideline cannot alter system behavior.
4. Schema-invalid extraction fails closed.

## Required tests

T1 schema/evidence validation; T2 malicious/contradictory fixtures; T4 human extraction accuracy by document type and campaign.

## Non-goals

Automatically enforcing unconfirmed proposals.

## Current implementation evidence (2026-08-24)

The bounded F05 slice passes its complete functional contract and required
T0-T3 gates under
`qa/runs/20260824-f05-ai-campaign-rule-extraction`. The application freezes the
exact F04 guideline version and checksum, server-owned F37 context, F48 release
snapshot, prompt/model/schema/policy versions, and F58 job identity before
calling the pinned local `qwen3-vl:2b-instruct` revision. Model output remains
untrusted and cannot supply trusted IDs or executable operations. Direct
proposals must resolve to deterministic stored anchors; inferred, uncertain,
conflicting, and duplicate proposals remain visibly distinct and immutable.

Status is `implemented`, not `evaluated`: the real-Qwen frozen T4 automatic
gates pass, but the required independent human review is still pending. F06
proposal storage itself never confirms or enforces rules. F06 now provides a
separate, authorized, immutable confirmation and activation workflow without
mutating any F05 proposal history.
