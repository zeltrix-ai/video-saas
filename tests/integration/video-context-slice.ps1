param(
    [string]$BaseUrl = 'http://127.0.0.1/takeclipps/api',
    [string]$FixtureA = 'E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
    [string]$FixtureB = 'E:\Clip SAAS\qa\runs\2026-08-23-full-site-test\fixtures\upload-test.mp4',
    [string]$FixtureC = 'E:\Clip SAAS\qa\runs\20260823-confirmed-problem-fixes\artifacts\shopify-first-15s.mp4',
    [string]$EvidencePath = 'E:\Clip SAAS\qa\runs\20260823-f02-f12-f37-f58-slice\t3-api-results.json'
)

$ErrorActionPreference = 'Stop'
$checks = [System.Collections.Generic.List[object]]::new()
$stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$password = "Slice-$stamp-Only!"

function Request {
    param([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form)
    $headers = @{ Accept = 'application/json' }
    if ($Csrf) { $headers['X-CSRF-Token'] = $Csrf }
    $args = @{ Uri = "$BaseUrl/$Path"; Method = $Method; Headers = $headers; SkipHttpErrorCheck = $true }
    if ($Session) { $args.WebSession = $Session }
    if ($null -ne $Body) { $args.ContentType = 'application/json'; $args.Body = ($Body | ConvertTo-Json -Depth 16 -Compress) }
    if ($Form) { $args.Form = $Form }
    $response = Invoke-WebRequest @args
    $json = $null
    try { $json = $response.Content | ConvertFrom-Json -Depth 30 } catch {}
    [pscustomobject]@{ Status = [int]$response.StatusCode; Json = $json; Raw = [string]$response.Content }
}

function Check([string]$Name,[bool]$Pass,[object]$Detail) {
    $checks.Add([pscustomobject]@{ name=$Name; pass=$Pass; detail=$Detail }) | Out-Null
    if ($Pass) { Write-Output "PASS $Name" } else { Write-Warning "FAIL $Name :: $Detail" }
}

function New-User([string]$Label) {
    $session = [Microsoft.PowerShell.Commands.WebRequestSession]::new()
    $response = Request POST 'auth/register.php' $session @{ email="slice-$Label-$stamp@takeclipps.test"; display_name="Slice $Label"; password=$password }
    Check "auth.$Label" ($response.Status -eq 201) "status=$($response.Status);user_id=$($response.Json.user_id);workspace_id=$($response.Json.workspace_id)"
    [pscustomobject]@{ Session=$session; UserId=[int]$response.Json.user_id; WorkspaceId=[int]$response.Json.workspace_id; Csrf=[string]$response.Json.csrf_token }
}

function Upload-Video([object]$User,[string]$Path,[string]$Name,[int]$ProjectId = 0) {
    $form = @{ video=Get-Item -LiteralPath $Path; workspace_id=[string]$User.WorkspaceId; project_name='Three source identity project'; video_name=$Name; objective='Identity isolation QA'; target_platform='YouTube Shorts' }
    if ($ProjectId -gt 0) { $form.project_id = [string]$ProjectId }
    Request POST 'uploads.php' $User.Session $null $User.Csrf $form
}

$owner = New-User 'owner'
$outsider = New-User 'outsider'
$first = Upload-Video $owner $FixtureA 'Source A — scene silence'
Check 'upload.first' ($first.Status -eq 201) $first.Raw
$projectId = [int]$first.Json.project_id
$second = Upload-Video $owner $FixtureB 'Source B — exact worker target' $projectId
$third = Upload-Video $owner $FixtureC 'Source C — Shopify excerpt' $projectId
Check 'upload.second.same_project' ($second.Status -eq 201 -and [int]$second.Json.project_id -eq $projectId) $second.Raw
Check 'upload.third.same_project' ($third.Status -eq 201 -and [int]$third.Json.project_id -eq $projectId) $third.Raw
$videoA,$videoB,$videoC = [int]$first.Json.video_id,[int]$second.Json.video_id,[int]$third.Json.video_id
$assetA,$assetB,$assetC = [int]$first.Json.media_asset_id,[int]$second.Json.media_asset_id,[int]$third.Json.media_asset_id
Check 'three.unique.video_ids' ((@($videoA,$videoB,$videoC) | Select-Object -Unique).Count -eq 3) "$videoA,$videoB,$videoC"

$videos = Request GET "videos.php?project_id=$projectId" $owner.Session
Check 'project.contains.three.videos' ($videos.Status -eq 200 -and $videos.Json.videos.Count -eq 3) $videos.Raw
Check 'new.videos.default.three' (($videos.Json.videos | Where-Object { $_.requested_clip_count -ne 3 -or $_.clip_count_mode -ne 'fixed' }).Count -eq 0) $videos.Raw

$settings = @(@($videoA,1),@($videoB,3),@($videoC,5))
foreach ($setting in $settings) {
    $response = Request PATCH 'videos.php' $owner.Session @{ action='settings'; project_id=$projectId; video_id=$setting[0]; clip_count_mode='fixed'; requested_clip_count=$setting[1] } $owner.Csrf
    Check "settings.video.$($setting[0]).$($setting[1])" ($response.Status -eq 200) $response.Raw
}
$tooMany = Request POST 'generations.php' $owner.Session @{ project_id=$projectId; video_id=$videoB; candidate_count=6; request_id="slice-over-max-$stamp" } $owner.Csrf
Check 'generation.maximum.five' ($tooMany.Status -eq 422) $tooMany.Raw

$rename = Request PATCH 'videos.php' $owner.Session @{ action='rename'; project_id=$projectId; video_id=$videoB; name='Source B — renamed but same identity' } $owner.Csrf
Check 'rename.stable.identity' ($rename.Status -eq 200 -and ($rename.Json.videos | Where-Object video_id -eq $videoB).name -eq 'Source B — renamed but same identity') $rename.Raw
$reorder = Request PATCH 'videos.php' $owner.Session @{ action='reorder'; project_id=$projectId; ordered_video_ids=@($videoC,$videoB,$videoA) } $owner.Csrf
$orderedIds = @($reorder.Json.videos | ForEach-Object { [int]$_.video_id })
Check 'reorder.stable.identities' ($reorder.Status -eq 200 -and ($orderedIds -join ',') -eq "$videoC,$videoB,$videoA") ($orderedIds -join ',')

$outsideList = Request GET "videos.php?video_id=$videoB" $outsider.Session
Check 'authorization.outside.workspace' ($outsideList.Status -eq 404) $outsideList.Raw
$implicitMulti = Request POST 'generations.php' $owner.Session @{ project_id=$projectId; request_id="slice-implicit-$stamp" } $owner.Csrf
Check 'multi.project.requires.selection' ($implicitMulti.Status -eq 422) $implicitMulti.Raw

$requestId = "slice-generate-$stamp"
$generationBody = @{ project_id=$projectId; video_id=$videoB; request_id=$requestId; target_platform='YouTube Shorts'; objective='Identity QA'; min_duration_ms=1000; max_duration_ms=5000; candidate_count=5; clip_count_mode='fixed'; mode='simple' }
$generation = Request POST 'generations.php' $owner.Session $generationBody $owner.Csrf
Check 'generation.selected.video' ($generation.Status -eq 202 -and [int]$generation.Json.video_id -eq $videoB) $generation.Raw
$replay = Request POST 'generations.php' $owner.Session $generationBody $owner.Csrf
Check 'generation.idempotent.replay' ($replay.Status -in @(200,202) -and [int]$replay.Json.processing_job_id -eq [int]$generation.Json.processing_job_id -and $replay.Json.idempotent_replay) $replay.Raw
$jobId = [int]$generation.Json.processing_job_id

$workerOutput = & 'E:\Clip SAAS\worker\.venv\Scripts\python.exe' 'E:\Clip SAAS\worker\takeclipps_worker.py' --once --skip-qwen --job-id $jobId 2>&1
$dispatchExit = $LASTEXITCODE
$deadline = [DateTime]::UtcNow.AddMinutes(8)
do {
    $job = Request GET "jobs.php?id=$jobId" $owner.Session
    if ($job.Status -ne 200 -or $job.Json.job.status_key -in @('succeeded','failed','cancelled')) { break }
    Start-Sleep -Milliseconds 700
} while ([DateTime]::UtcNow -lt $deadline)
Check 'worker.dispatch.claimed' ($dispatchExit -eq 0 -or [int]$job.Json.job.attempts -ge 1) (($workerOutput -join "`n") + " status=$($job.Json.job.status_key)")
Check 'job.video.progress.attempts' ($job.Status -eq 200 -and [int]$job.Json.job.video_id -eq $videoB -and [int]$job.Json.job.attempts -eq 1 -and $job.Json.job.status_key -eq 'succeeded') $job.Raw

$bCandidates = Request GET "candidates.php?project_id=$projectId&video_id=$videoB" $owner.Session
$aCandidates = Request GET "candidates.php?project_id=$projectId&video_id=$videoA" $owner.Session
Check 'candidates.only.video.b' ($bCandidates.Status -eq 200 -and [int]$bCandidates.Json.video_id -eq $videoB -and $bCandidates.Json.candidates.Count -ge 1 -and $bCandidates.Json.candidates.Count -le 5) $bCandidates.Raw
Check 'requested.count.is.ceiling' ($bCandidates.Json.candidates.Count -lt 5) "returned=$($bCandidates.Json.candidates.Count),requested=5"
Check 'video.a.has.no.video.b.candidates' ($aCandidates.Status -eq 200 -and $aCandidates.Json.candidates.Count -eq 0) $aCandidates.Raw
$candidateId = [int]($bCandidates.Json.candidates | Select-Object -First 1).clip_candidate_id
$context = Request GET "video-context.php?project_id=$projectId&video_id=$videoB&clip_candidate_id=$candidateId" $owner.Session
$staleContext = Request GET "video-context.php?project_id=$projectId&video_id=$videoA&clip_candidate_id=$candidateId" $owner.Session
Check 'chat.ready.context.exact' ($context.Status -eq 200 -and [int]$context.Json.context.video_id -eq $videoB -and [int]$context.Json.context.clip_candidate_id -eq $candidateId) $context.Raw
Check 'stale.cross.video.context.rejected' ($staleContext.Status -eq 409) $staleContext.Raw

$archive = Request PATCH 'videos.php' $owner.Session @{ action='archive'; project_id=$projectId; video_id=$videoA } $owner.Csrf
$remaining = @($archive.Json.videos | ForEach-Object { [int]$_.video_id })
Check 'archive.one.preserves.siblings' ($archive.Status -eq 200 -and $remaining.Count -eq 2 -and $remaining -contains $videoB -and $remaining -contains $videoC) ($remaining -join ',')

$single = Upload-Video $owner $FixtureA 'Legacy single source'
$singleCandidates = Request GET "candidates.php?project_id=$($single.Json.project_id)" $owner.Session
Check 'single.video.project.compatibility' ($single.Status -eq 201 -and $singleCandidates.Status -eq 200 -and [int]$singleCandidates.Json.video_id -eq [int]$single.Json.video_id) $singleCandidates.Raw

$summary = [pscustomobject]@{
    run_id='20260823-f02-f12-f37-f58-slice'; generated_at=(Get-Date).ToUniversalTime().ToString('o');
    project_id=$projectId; video_ids=@($videoA,$videoB,$videoC); asset_ids=@($assetA,$assetB,$assetC); job_id=$jobId; candidate_id=$candidateId;
    passed=($checks | Where-Object pass).Count; failed=($checks | Where-Object { -not $_.pass }).Count; checks=$checks
}
$summary | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $EvidencePath -Encoding utf8
Write-Output "RESULT passed=$($summary.passed) failed=$($summary.failed) evidence=$EvidencePath"
if ($summary.failed) { exit 1 }
exit 0
