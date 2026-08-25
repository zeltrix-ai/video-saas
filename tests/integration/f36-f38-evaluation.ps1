param(
  [string]$EvidenceRoot='E:\Clip SAAS\qa\runs\20260824-f36-f38-specialist-plan-foundation\T4'
)
$ErrorActionPreference='Stop'
$python='E:\Clip SAAS\worker\.venv\Scripts\python.exe'
$report=Join-Path $EvidenceRoot 'technical-evaluation.json'
New-Item -ItemType Directory -Force -Path $EvidenceRoot|Out-Null
& $python 'scripts/run_f36_f38_evaluation.py' --manifest 'evals/manifests/f40-multi-niche-v1.json' --output $report
if($LASTEXITCODE-ne0){throw 'F36/F38 technical evaluation failed.'}
$result=Get-Content -Raw -LiteralPath $report|ConvertFrom-Json -Depth 80
$checks=@(
  @{name='frozen.manifest.unchanged';pass=$result.manifest_sha256-eq'1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E'},
  @{name='all.six.multiniche.cases.pass';pass=$result.aggregate.passed-eq6-and$result.aggregate.failed-eq0},
  @{name='resource.metrics.recorded';pass=$result.aggregate.latency_ms_p95-ge0-and$result.aggregate.peak_memory_bytes-gt0-and$result.aggregate.cost_usd-eq0},
  @{name='failure.and.cache.contracts.per.case';pass=@($result.cases|Where-Object{-not$_.optional_failure_visible-or-not$_.required_failure_blocked-or-not$_.compatible_cache_reused}).Count-eq0},
  @{name='quality.slices.recorded';pass=@($result.slices.psobject.Properties).Count-ge20},
  @{name='fake.is.explicit.no.Qwen.claim';pass=-not$result.system.real_qwen_exercised-and-not$result.system.real_qwen_quality_claimed-and$result.system.adapter-eq'deterministic-contract-fake.v1'},
  @{name='human.review.correctly.not.required';pass=$result.human_review.status-eq'not_required'},
  @{name='promotion.scope.is.bounded';pass=$result.promotion_scope-like'T0-T3 functional*'}
)
$checks|ForEach-Object{"$(if($_.pass){'PASS'}else{'FAIL'}) $($_.name)"}
$summary=[pscustomobject]@{passed=@($checks|Where-Object pass).Count;failed=@($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$summary|ConvertTo-Json -Depth 12|Set-Content -LiteralPath (Join-Path $EvidenceRoot 'results.json') -Encoding utf8
"RESULT passed=$($summary.passed) failed=$($summary.failed)"
if($summary.failed){exit 1};exit 0
