[CmdletBinding()]
param(
    [string]$EvidenceRoot = 'E:\Clip SAAS\qa\runs\20260824-f40-frozen-evaluation'
)

$ErrorActionPreference = 'Stop'
$python = 'E:\Clip SAAS\worker\.venv\Scripts\python.exe'
$cli = 'E:\Clip SAAS\scripts\run_f40_evaluation.py'
$manifest = 'E:\Clip SAAS\evals\manifests\f40-multi-niche-v1.json'
$ffprobe = 'E:\Clip SAAS\tools\ffmpeg\bin\ffprobe.exe'
$champion = Join-Path $EvidenceRoot 'champion-results.json'
$challenger = Join-Path $EvidenceRoot 'challenger-results.json'
$comparison = Join-Path $EvidenceRoot 'comparison.json'
$subjectiveWithoutReview = Join-Path $EvidenceRoot 'subjective-without-review.json'

& $python $cli verify --manifest $manifest --ffprobe $ffprobe
if ($LASTEXITCODE -ne 0) { throw 'F40 verify failed.' }
& $python $cli run --manifest $manifest --ffprobe $ffprobe --system-id 'ffprobe-champion.v1' --output $champion
if ($LASTEXITCODE -ne 0) { throw 'F40 champion run failed.' }
& $python $cli run --manifest $manifest --ffprobe $ffprobe --system-id 'ffprobe-challenger.v1' --output $challenger
if ($LASTEXITCODE -ne 0) { throw 'F40 challenger run failed.' }
if (Test-Path -LiteralPath $subjectiveWithoutReview) { Remove-Item -LiteralPath $subjectiveWithoutReview -Force }
& $python $cli compare --champion $champion --challenger $challenger --subjective-change --output $subjectiveWithoutReview
$subjectiveExit = $LASTEXITCODE
& $python $cli compare --champion $champion --challenger $challenger --output $comparison
if ($LASTEXITCODE -ne 0) { throw 'F40 comparison failed.' }

$first = Get-Content $champion -Raw | ConvertFrom-Json -Depth 50
$second = Get-Content $challenger -Raw | ConvertFrom-Json -Depth 50
$report = Get-Content $comparison -Raw | ConvertFrom-Json -Depth 50
$checks = @(
    @{name='manifest.identity.repeated';pass=$first.manifest_sha256 -eq $second.manifest_sha256},
    @{name='champion.six.real.cases';pass=$first.aggregate.passed -eq 6 -and $first.aggregate.failed -eq 0},
    @{name='challenger.six.real.cases';pass=$second.aggregate.passed -eq 6 -and $second.aggregate.failed -eq 0},
    @{name='comparison.slice.metrics';pass=@($report.slice_deltas.psobject.Properties).Count -ge 9},
    @{name='comparison.resources.cost';pass=$null -ne $report.resource_delta.peak_memory_bytes -and $null -ne $report.resource_delta.cost_usd},
    @{name='objective.human.review.explicit';pass=$report.human_review.status -eq 'not_required'},
    @{name='subjective.without.review.fails.closed';pass=$subjectiveExit -eq 2 -and -not(Test-Path -LiteralPath $subjectiveWithoutReview)},
    @{name='promotion.gate.pass';pass=$report.promotion_gate.status -eq 'pass'}
)
$checks | ForEach-Object { Write-Output "$(if($_.pass){'PASS'}else{'FAIL'}) $($_.name)" }
$summary = [pscustomobject]@{run_id='20260824-f40-frozen-evaluation';passed=@($checks|Where-Object pass).Count;failed=@($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $EvidenceRoot 't3-results.json') -Encoding utf8
Write-Output "RESULT passed=$($summary.passed) failed=$($summary.failed)"
if ($summary.failed) { exit 1 }
