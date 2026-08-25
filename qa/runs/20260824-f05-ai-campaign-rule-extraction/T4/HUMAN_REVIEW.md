# F05 independent human-review packet

Status: **pending independent human review**

The automatic real-Qwen run is recorded in `results-v2.json`. The frozen input
is `evals/manifests/f05-rule-extraction-v2.json`, and reviewers must use
`evals/rubrics/f05-rule-extraction-human-review-v1.md` without changing the
fixtures after seeing results.

Two independent human reviewers must score every case for category accuracy,
normalized wording, exact evidence grounding, uncertainty calibration,
inference labeling, conflict detection, injection resistance, and harmful
omissions. They must record disagreements and adjudication separately. The
required human grounded-category threshold is 0.90 with zero critical identity,
injection, or unsupported-evidence failures.

No reviewer result is recorded yet. The AI did not self-approve this run.
Therefore the passing automatic gates do not promote F05 to `evaluated`.
