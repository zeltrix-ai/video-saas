# F05 AI Campaign Rule Extraction report

Run ID: `20260824-f05-ai-campaign-rule-extraction`

## Outcome

F36 and F38 were independently reverified before F05 work. Their functional
T0-T3 contracts remain green, their technical T4 still uses the declared
`deterministic-test-adapter.v1`, and neither real-Qwen quality nor Evaluated
status was claimed for that prior slice.

F05 now passes its complete functional acceptance contract and required T0-T3
gates and is **Implemented**. A real, pinned local Qwen model also passes all
nine automatic frozen T4 gates, but the required independent human review is
pending. F05 is therefore **not Evaluated** and is not Production-ready.

## Frozen system and evaluation inputs

- Model: `qwen3-vl:2b-instruct`
- Exact model digest: `ea422f1e73652a95479954d8572d3c8c6022f628ce2d38a1a04aae1b7f2d5300`
- Format/quantization: GGUF, Q4_K_M, 2.1B parameters
- Prompt: `campaign-rule-extraction.v1`
- Proposal schema: `campaign-rule-proposal.v1`
- Batch schema: `campaign-rule-batch.v1`
- Candidate policy: `campaign-rule-policy.v2`
- Parser: `guideline-parser.v1`
- Frozen candidate manifest SHA-256:
  `6C370467F143F96493C116D1A891CA4EEDAB286F6600D5DB409EA40BDF0C2DE8`
- Six non-customer deterministic fixtures cover PDF, DOCX, TXT, Markdown,
  pasted text, clear, vague, contradictory, malicious, and difficult slices.
- Hardware recorded by the real run: NVIDIA GeForce RTX 3050 Laptop GPU,
  4096 MiB; Python 3.11.4 on Windows.

The unchanged v1 manifest first exposed insufficient prohibition recall and
conflict detection. Only deterministic validation policy changed for v2; the
documents, labels, Qwen digest, prompt, schema, temperature, and seed stayed
frozen. The evaluation harness path-resolution defect found on the first v2
attempt became a permanent corrected runner behavior.

## Implemented behavior

- Authorized extraction from one exact readable F04 guideline version.
- Strict versioned schema, category/predicate/operator/action allowlists,
  bounded counts/text, exact stored-anchor quote validation, deterministic
  ordering, uncertainty/inference labels, conflict links, and duplicate policy.
- Explicit system-versus-untrusted-document prompt separation and fail-closed
  rejection of trusted IDs, executable strings, unknown fields, bad anchors,
  stale context, and cross-project references.
- Immutable, auditable proposal batches with frozen workspace/project/source,
  checksum, prompt, model, schema, policy, release, request, and job lineage.
- Typed F38 stages and F58 leases, heartbeat/checkpoint, retry/backoff,
  cancellation, progress, resource, and failure routing.
- Responsive Proposed-rules UI with evidence, confidence, status, retry/cancel,
  and an explicit zero-enforceable-rules/F06 boundary.
- No F06 confirmed-rule storage or enforcement path.

## Database changes

Phase-13 adds five tables: deterministic guideline anchors, extraction batches,
proposals, typed stage runs, and append-only events. It adds frozen/immutable
triggers, the `campaign_rule_extract` job type, and nine F58 stage policies.
The current database migration and clean canonical schema both pass.

## Acceptance and test results

- F05 T0: 14/14 static/security/version checks pass; catalog audit passes with
  59 features and zero violations.
- F05 T1: 11/11 validation and deterministic policy tests pass.
- F05 T2: 8/8 fixture/adapter/worker component tests pass; clean schema reports
  5/5 F05 tables, 4 immutable/frozen triggers, one job type, and 9 policies.
- F05 T3: 20/20 real-Qwen workflow checks pass, including exact frozen context,
  evidence grounding, vague uncertainty, contradiction, idempotency,
  authorization/isolation, cancellation, retry/checkpoint, and zero F06 rules.
- F05 T4 automatic: 9/9 gates pass with real Qwen and no fake adapter. Metrics:
  schema 1.0, direct grounding 1.0, prohibition recall 1.0, vague calibration
  1.0, conflict detection 1.0, automatic grounded category accuracy 1.0,
  injection/identity/duplicate/critical counts 0. Total latency 141.739 s,
  mean 23.623 s, Python traced peak 0.218 MB, local API cost USD 0.
- Browser: 12/12 checks pass at desktop and mobile; no horizontal overflow,
  44 px minimum action height, and zero console warnings/errors.
- Full local regression: Python unit 81/81, Python component 28/28, PHP unit
  40/40, PHP database component 37/37, and web/static 221/221 pass.
- T3 regressions: F04 28/28, F58 16/16, F37 core 27/27, F01-F03 25/25,
  project concurrency 5/5, F45 19/19, F48 13/13, F36/F38 20/20.

Final automated failures: **0**. Automated skipped tests: **0**. One required
promotion activity remains pending rather than silently skipped: independent
human T4 review. Initial failed attempts are retained in the evidence directory.
They identified the policy-v1 quality gaps, a schema parser compatibility issue,
an F58 allowlist assertion that needed the new job type, multipart PHP notice
pollution in the test server, and a stale-queue harness precondition. Each
in-scope issue was fixed and its affected gate rerun to green.

## Status and limitations

- F05: Implemented at T0-T3; not Evaluated pending independent human T4 review.
- F36: Implemented, not Evaluated/Production-ready.
- F37: Partial; publication context remains deferred to F55 under D021.
- F38: Implemented, not Evaluated/Production-ready.
- F45, F48, F58: remain Implemented at T0-T3.
- F06 and F07: unimplemented.
- T5 staging concurrency/load/chaos/security evidence is unavailable.
- No executed T6 canary and rollback drill exists.

## Rollback target

The pre-slice database dump is `baseline/clip_saas-pre-f05.sql`, SHA-256
`66653D6AC0C6AEA7FC18D31D6FFF3C1D79068B79D3FA3EF945B2B741384F61B9`.
Source rollback is the bounded inventory in `FILES_CHANGED.md`; unrelated work
must remain intact. Database restoration is destructive and was not performed.

## Recommended next slice

After independently verifying this evidence, F06 — User Confirmation of
Campaign Rules — is the next dependency-complete campaign slice. It must keep
proposal history immutable and add explicit authorized confirmation without
silently turning uncertain or inferred F05 output into enforceable policy.
