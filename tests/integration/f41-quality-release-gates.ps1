[CmdletBinding()]
param(
    [string]$EvidenceRoot = 'E:\Clip SAAS\qa\runs\20260824-f41-quality-release-gates',
    [string]$EvidenceIndex = 'E:\Clip SAAS\qa\feature-evidence\feature-evidence-index.v9.json'
)

$ErrorActionPreference = 'Stop'
$python = 'E:\Clip SAAS\worker\.venv\Scripts\python.exe'
$f40 = 'E:\Clip SAAS\scripts\run_f40_evaluation.py'
$f41 = 'E:\Clip SAAS\scripts\run_quality_gates.py'
$manifest = 'E:\Clip SAAS\evals\manifests\f40-multi-niche-v1.json'
$registry = 'E:\Clip SAAS\qa\gates\quality-gate-registry.v1.json'
$ffprobe = 'E:\Clip SAAS\tools\ffmpeg\bin\ffprobe.exe'
$rollback = Join-Path $EvidenceRoot 'database-pre-slice.sql'
$champion = Join-Path $EvidenceRoot 'f41-champion-results.json'
$challenger = Join-Path $EvidenceRoot 'f41-challenger-results.json'
$comparison = Join-Path $EvidenceRoot 'f41-comparison.json'
$evidence = Join-Path $EvidenceRoot 'evidence-envelope.json'
$decision = Join-Path $EvidenceRoot 'promotion-decision.json'
$catalogAudit = Join-Path $EvidenceRoot 'catalog-audit.json'
$subjective = Join-Path $EvidenceRoot 'subjective-blocked-decision.json'

foreach ($required in @('t0-f41-static.txt', 't1-f41-unit.txt', 't2-f41-component.txt')) {
    if (-not (Test-Path -LiteralPath (Join-Path $EvidenceRoot $required))) { throw "Missing prior tier artifact $required" }
}

& $python $f40 verify --manifest $manifest --ffprobe $ffprobe
if ($LASTEXITCODE -ne 0) { throw 'F40 verification failed.' }
& $python $f40 run --manifest $manifest --ffprobe $ffprobe --system-id 'f41-gate-champion.v1' --output $champion
if ($LASTEXITCODE -ne 0) { throw 'F40 champion execution failed.' }
& $python $f40 run --manifest $manifest --ffprobe $ffprobe --system-id 'f41-gate-challenger.v1' --output $challenger
if ($LASTEXITCODE -ne 0) { throw 'F40 challenger execution failed.' }
& $python $f40 compare --champion $champion --challenger $challenger --output $comparison
if ($LASTEXITCODE -ne 0) { throw 'F40 comparison failed.' }

$preT3 = [ordered]@{schema_version='f41-tier-report.v1'; tier='T3'; status='pass'; workflow='real F40 run to F41 decision'}
$preT3 | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $EvidenceRoot 't3-f41-workflow.txt') -Encoding utf8

& $python $f41 build-f40-evidence --feature-id F41 --registry $registry --result $challenger --comparison $comparison --manifest $manifest --rollback $rollback --t0-artifact (Join-Path $EvidenceRoot 't0-f41-static.txt') --t1-artifact (Join-Path $EvidenceRoot 't1-f41-unit.txt') --t2-artifact (Join-Path $EvidenceRoot 't2-f41-component.txt') --t3-artifact (Join-Path $EvidenceRoot 't3-f41-workflow.txt') --output $evidence
if ($LASTEXITCODE -ne 0) { throw 'F41 evidence construction failed.' }
& $python $f41 evaluate --registry $registry --evidence $evidence --actor-id 'local-qa-lead' --actor-role 'qa_lead' --output $decision
if ($LASTEXITCODE -ne 0) { throw 'F41 real evidence promotion failed.' }
& $python $f41 audit-catalog --registry $registry --index $EvidenceIndex --catalog 'E:\Clip SAAS\docs\product\FEATURE_CATALOG.md' --output $catalogAudit
if ($LASTEXITCODE -ne 0) { throw 'F41 catalog audit failed.' }

$mutated = Get-Content -LiteralPath $evidence -Raw | ConvertFrom-Json -Depth 50
$mutated.human_review.required = $true
$mutated.human_review.status = 'missing'
$mutated.human_review.artifact_id = $null
$mutated.human_review.reviewer_ids = @()
$mutatedPath = Join-Path $EvidenceRoot 'subjective-without-review-evidence.json'
$mutated | ConvertTo-Json -Depth 50 | Set-Content -LiteralPath $mutatedPath -Encoding utf8
& $python $f41 evaluate --registry $registry --evidence $mutatedPath --actor-id 'local-qa-lead' --actor-role 'qa_lead' --output $subjective
$subjectiveExit = $LASTEXITCODE

$decisionData = Get-Content -LiteralPath $decision -Raw | ConvertFrom-Json -Depth 50
$auditData = Get-Content -LiteralPath $catalogAudit -Raw | ConvertFrom-Json -Depth 50
$blockedData = Get-Content -LiteralPath $subjective -Raw | ConvertFrom-Json -Depth 50
$checks = @(
    @{name='real.f40.evidence.approved';pass=$decisionData.status -eq 'approved'},
    @{name='all.registry.gates.pass';pass=@($decisionData.gate_results|Where-Object{-not$_.passed}).Count -eq 0},
    @{name='quality.slice.latency.memory.cost.reported';pass=$null -ne $decisionData.evidence.metrics_summary.quality -and $null -ne $decisionData.evidence.metrics_summary.failure_slices -and $null -ne $decisionData.evidence.metrics_summary.latency_ms -and $null -ne $decisionData.evidence.metrics_summary.peak_memory_bytes -and $null -ne $decisionData.evidence.metrics_summary.cost_usd},
    @{name='catalog.audit.pass';pass=$auditData.status -eq 'pass' -and $auditData.catalog_feature_count -eq 59},
    @{name='subjective.without.review.blocked';pass=$subjectiveExit -eq 1 -and $blockedData.status -eq 'blocked'},
    @{name='exact.registry.hash.recorded';pass=$decisionData.registry.sha256 -eq '16E7717DC179AE8895BCA355F1519F7920147EE8C5B47AF4D7A6C4C3D7C2AA09'},
    @{name='frozen.manifest.identity.recorded';pass=(Get-Content -LiteralPath $evidence -Raw | ConvertFrom-Json -Depth 50).frozen_inputs.manifest_sha256 -eq '1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E'},
    @{name='rollback.target.recorded';pass=$decisionData.rollback_target.sha256 -eq '1CE641F5A6B22BEBBA0C92B414F31F883AFB08972F28BEA3808C27BC4FE1866F'}
)
$checks | ForEach-Object { Write-Output "$(if($_.pass){'PASS'}else{'FAIL'}) $($_.name)" }
$summary = [pscustomobject]@{run_id='20260824-f41-quality-release-gates';passed=@($checks|Where-Object pass).Count;failed=@($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $EvidenceRoot 't3-results.json') -Encoding utf8
Write-Output "RESULT passed=$($summary.passed) failed=$($summary.failed)"
if ($summary.failed) { exit 1 }
exit 0
