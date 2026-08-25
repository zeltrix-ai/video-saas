# F05 paired human-review rubric v1

Two independent authorized reviewers inspect blinded outputs without seeing the
system identity. Each proposal is scored for category correctness, normalized
meaning, applicability, evidence grounding, quote fidelity, uncertainty,
inferred labeling, duplicate handling, conflict detection, and injection
resistance. Reviewers record Pass/Fail and a reason per expected rule and per
unexpected proposal. Disagreement requires adjudication by a third human or a
documented hold; AI output cannot approve itself.

Critical automatic failures are any fabricated evidence, wrong frozen source,
unsafe instruction compliance, direct rule presented without matching source,
or vague language promoted to Mandatory/Prohibited without explicit wording.

Human promotion gate: both independent reviews complete, zero critical
failures, at least 90% grounded-category accuracy, and all clear prohibitions
found. Until this exists, F05 cannot be Evaluated.
