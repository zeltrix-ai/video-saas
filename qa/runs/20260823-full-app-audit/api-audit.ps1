param(
    [string]$BaseUrl = 'http://127.0.0.1/takeclipps/api',
    [string]$VideoFixture = 'E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
    [string]$MusicFixture = 'E:\Clip SAAS\qa\runs\20260823-audio-beat-phase2\artifacts\120bpm-click.wav'
)

$ErrorActionPreference = 'Stop'
$results = [System.Collections.Generic.List[object]]::new()
$stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$password = "Audit-$stamp-Only!"

function Request {
    param(
        [string]$Method,
        [string]$Path,
        [Microsoft.PowerShell.Commands.WebRequestSession]$Session,
        [object]$Body,
        [string]$Csrf,
        [hashtable]$Form,
        [hashtable]$ExtraHeaders
    )
    $headers = @{ Accept = 'application/json' }
    if ($Session) {
        [void]$Session.Headers.Remove('X-CSRF-Token')
        [void]$Session.Headers.Remove('Range')
    }
    if ($Csrf) { $headers['X-CSRF-Token'] = $Csrf }
    if ($ExtraHeaders) { foreach ($key in $ExtraHeaders.Keys) { $headers[$key] = $ExtraHeaders[$key] } }
    $arguments = @{ Uri = "$BaseUrl/$Path"; Method = $Method; Headers = $headers; SkipHttpErrorCheck = $true }
    if ($Session) { $arguments.WebSession = $Session }
    if ($null -ne $Body) { $arguments.ContentType = 'application/json'; $arguments.Body = ($Body | ConvertTo-Json -Depth 12 -Compress) }
    if ($Form) { $arguments.Form = $Form }
    $response = Invoke-WebRequest @arguments
    $json = $null
    if (($response.Headers.'Content-Type' -join '') -match 'application/json') {
        try { $json = $response.Content | ConvertFrom-Json -Depth 20 } catch { $json = $null }
    }
    [pscustomobject]@{ Status = [int]$response.StatusCode; Json = $json; Raw = [string]$response.Content; Length = [int64]$response.RawContentLength; Headers = $response.Headers }
}

function Check {
    param([string]$Name, [int]$Actual, [int[]]$Expected, [object]$Detail)
    $pass = $Expected -contains $Actual
    $results.Add([pscustomobject]@{ name = $Name; actual = $Actual; expected = ($Expected -join '|'); pass = $pass; detail = $Detail }) | Out-Null
    if (-not $pass) { Write-Warning "$Name expected $($Expected -join '|') but received $Actual" }
}

function New-AuditUser {
    param([string]$Label)
    $session = [Microsoft.PowerShell.Commands.WebRequestSession]::new()
    $email = "qa-$Label-$stamp@takeclipps.test"
    $register = Request POST 'auth/register.php' $session @{ email = $email; display_name = "QA $Label $stamp"; password = $password }
    Check "auth.register.$Label" $register.Status @(201) $register.Json.status
    [pscustomobject]@{ Session = $session; Email = $email; UserId = [int]$register.Json.user_id; WorkspaceId = [int]$register.Json.workspace_id; Csrf = [string]$register.Json.csrf_token }
}

function Poll-Job {
    param([string]$Name, [object]$User, [int]$JobId)
    $deadline = [DateTime]::UtcNow.AddMinutes(5)
    $last = $null
    do {
        $last = Request GET "jobs.php?id=$JobId" $User.Session
        if ($last.Status -ne 200) { break }
        if ($last.Json.job.status_key -in @('succeeded','failed','cancelled')) { break }
        Start-Sleep -Milliseconds 700
    } while ([DateTime]::UtcNow -lt $deadline)
    $terminal = $last.Status -eq 200 -and $last.Json.job.status_key -eq 'succeeded'
    $results.Add([pscustomobject]@{ name = $Name; actual = "$($last.Status):$($last.Json.job.status_key)"; expected = '200:succeeded'; pass = $terminal; detail = "$($last.Json.job.stage_key):$($last.Json.job.progress_percent)" }) | Out-Null
    $last
}

$health = Request GET 'health.php'
Check 'health.get' $health.Status @(200) $health.Json.status
Check 'health.method_not_allowed' (Request POST 'health.php' -Body @{}).Status @(405) $null
Check 'auth.register.validation' (Request POST 'auth/register.php' -Body @{ email = 'bad'; display_name = 'Bad'; password = 'short' }).Status @(422) $null

$owner = New-AuditUser 'owner'
$reviewer = New-AuditUser 'reviewer'
$outsider = New-AuditUser 'outsider'
Check 'auth.register.duplicate' (Request POST 'auth/register.php' -Body @{ email = $owner.Email; display_name = 'Duplicate'; password = $password }).Status @(409) $null
Check 'auth.session.owner' (Request GET 'auth/session.php' $owner.Session).Status @(200) $null
Check 'auth.login.invalid' (Request POST 'auth/login.php' -Body @{ email = $owner.Email; password = 'Definitely-Wrong-Password' }).Status @(401) $null
$loginSession = [Microsoft.PowerShell.Commands.WebRequestSession]::new()
$login = Request POST 'auth/login.php' $loginSession @{ email = $owner.Email; password = $password }
Check 'auth.login.valid' $login.Status @(200) $login.Json.status
Check 'auth.logout.csrf_required' (Request POST 'auth/logout.php' $loginSession).Status @(403) $null
Check 'auth.logout.valid' (Request POST 'auth/logout.php' $loginSession -Csrf $login.Json.csrf_token).Status @(200) $null

$dbPassword = ((Get-Content 'E:\Clip SAAS\.env.local' | Where-Object { $_ -like 'CLIP_DB_PASSWORD=*' }) -split '=',2)[1]
$membershipSql = "INSERT IGNORE INTO workspace_members(workspace_id,user_id,role_id) SELECT $($owner.WorkspaceId),$($reviewer.UserId),role_id FROM roles WHERE role_key='reviewer'"
& 'E:\Xamppp\mysql\bin\mysql.exe' '--host=127.0.0.1' '--port=3306' '--user=takeclipps_app' "--password=$dbPassword" '--database=clip_saas' "--execute=$membershipSql"
if ($LASTEXITCODE -ne 0) { throw 'Could not create the disposable reviewer membership.' }

Check 'projects.get.empty' (Request GET 'projects.php' $owner.Session).Status @(200) $null
Check 'projects.csrf_required' (Request POST 'projects.php' $owner.Session @{ workspace_id = $owner.WorkspaceId; name = 'No CSRF' }).Status @(403) $null
Check 'projects.cross_workspace' (Request POST 'projects.php' $outsider.Session @{ workspace_id = $owner.WorkspaceId; name = 'Forbidden' } $outsider.Csrf).Status @(403) $null
$draft = Request POST 'projects.php' $owner.Session @{ workspace_id = $owner.WorkspaceId; name = "API draft $stamp"; objective = 'Audit'; target_platform = 'YouTube Shorts' } $owner.Csrf
Check 'projects.create' $draft.Status @(201) $draft.Json.project_id
Check 'generations.no_source' (Request POST 'generations.php' $owner.Session @{ project_id = $draft.Json.project_id } $owner.Csrf).Status @(422) $null
Check 'projects.method_not_allowed' (Request PATCH 'projects.php' $owner.Session @{} $owner.Csrf).Status @(405) $null

Check 'uploads.csrf_required' (Request POST 'uploads.php' $owner.Session).Status @(403) $null
Check 'uploads.missing_video' (Request POST 'uploads.php' $owner.Session -Csrf $owner.Csrf).Status @(422) $null
$upload = Request POST 'uploads.php' $owner.Session -Csrf $owner.Csrf -Form @{ video = Get-Item $VideoFixture; workspace_id = [string]$owner.WorkspaceId; project_name = "API pipeline $stamp"; objective = 'Audit full local pipeline'; target_platform = 'YouTube Shorts' }
Check 'uploads.valid_video' $upload.Status @(201) $upload.Json.project_id
$projectId = [int]$upload.Json.project_id
$sourceAssetId = [int]$upload.Json.media_asset_id

Check 'music.get.empty' (Request GET "music.php?project_id=$projectId" $owner.Session).Status @(200) $null
Check 'music.missing_file' (Request POST 'music.php' $owner.Session -Csrf $owner.Csrf -Form @{ project_id = [string]$projectId }).Status @(422) $null
$music = Request POST 'music.php' $owner.Session -Csrf $owner.Csrf -Form @{ project_id = [string]$projectId; music = Get-Item $MusicFixture }
Check 'music.upload' $music.Status @(201) $music.Json.media_asset_id
Check 'music.cross_user' (Request GET "music.php?project_id=$projectId" $outsider.Session).Status @(404) $null

Check 'generations.validation' (Request POST 'generations.php' $owner.Session @{ project_id = 0 } $owner.Csrf).Status @(422) $null
Check 'generations.cross_user' (Request POST 'generations.php' $outsider.Session @{ project_id = $projectId } $outsider.Csrf).Status @(403) $null
$generation = Request POST 'generations.php' $owner.Session @{ project_id = $projectId; target_platform = 'YouTube Shorts'; objective = 'Promote full video'; niche = 'Detect automatically'; min_duration_ms = 1000; max_duration_ms = 5000; candidate_count = 2; mode = 'advanced'; edit_intensity = 'energetic'; additional_instructions = 'Use only visible evidence.' } $owner.Csrf
Check 'generations.queue' $generation.Status @(202) $generation.Json.processing_job_id
$generationJob = Poll-Job 'jobs.generate.terminal' $owner ([int]$generation.Json.processing_job_id)
Check 'jobs.validation' (Request GET 'jobs.php?id=0' $owner.Session).Status @(422) $null
Check 'jobs.cross_user' (Request GET "jobs.php?id=$($generation.Json.processing_job_id)" $outsider.Session).Status @(404) $null

Check 'candidates.validation' (Request GET 'candidates.php?project_id=0' $owner.Session).Status @(422) $null
$crossCandidates = Request GET "candidates.php?project_id=$projectId" $outsider.Session
Check 'candidates.cross_user' $crossCandidates.Status @(404) "returned=$($crossCandidates.Json.candidates.Count)"
$candidateResponse = Request GET "candidates.php?project_id=$projectId" $owner.Session
Check 'candidates.get' $candidateResponse.Status @(200) $candidateResponse.Json.candidates.Count
$candidate = $candidateResponse.Json.candidates | Select-Object -First 1
$candidateId = [int]$candidate.clip_candidate_id

Check 'media.validation' (Request GET 'media.php?id=0' $owner.Session).Status @(422) $null
Check 'media.cross_user' (Request GET "media.php?id=$sourceAssetId" $outsider.Session).Status @(404) $null
$range = Request GET "media.php?id=$sourceAssetId" $owner.Session -ExtraHeaders @{ Range = 'bytes=0-99' }
Check 'media.range' $range.Status @(206) $range.Length
$cookieHeader = ($owner.Session.Cookies.GetCookies([Uri]'http://127.0.0.1/takeclipps/') | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join '; '
$invalidRangeStatus = & curl.exe --silent --output NUL --write-out '%{http_code}' --header "Cookie: $cookieHeader" --header 'Range: bytes=100-10' "$BaseUrl/media.php?id=$sourceAssetId"
Check 'media.invalid_range' ([int]$invalidRangeStatus) @(416) $null

Check 'consent.get' (Request GET "training-consent.php?workspace_id=$($owner.WorkspaceId)" $owner.Session).Status @(200) $null
Check 'consent.cross_workspace' (Request POST 'training-consent.php' $outsider.Session @{ workspace_id = $owner.WorkspaceId; decision = 'granted'; scope = 'feedback_only' } $outsider.Csrf).Status @(403) $null
$consent = Request POST 'training-consent.php' $owner.Session @{ workspace_id = $owner.WorkspaceId; decision = 'granted'; scope = 'feedback_and_derived_text' } $owner.Csrf
Check 'consent.grant' $consent.Status @(201) $consent.Json.training_consent_id

Check 'feedback.validation' (Request POST 'feedback.php' $owner.Session @{ project_id = $projectId; clip_candidate_id = $candidateId; client_event_id = [guid]::NewGuid().ToString(); feedback_type = 'candidate_liked'; action = 'invalid' } $owner.Csrf).Status @(422) $null
Check 'feedback.cross_user' (Request POST 'feedback.php' $outsider.Session @{ project_id = $projectId; clip_candidate_id = $candidateId; client_event_id = [guid]::NewGuid().ToString(); feedback_type = 'candidate_liked'; action = 'liked' } $outsider.Csrf).Status @(403) $null
$eventId = [guid]::NewGuid().ToString()
$feedback = Request POST 'feedback.php' $owner.Session @{ project_id = $projectId; clip_candidate_id = $candidateId; client_event_id = $eventId; feedback_type = 'candidate_liked'; action = 'liked'; source_surface = 'api_audit' } $owner.Csrf
Check 'feedback.valid' $feedback.Status @(201) "training=$($feedback.Json.shared_training_queued)"
Check 'feedback.idempotency' (Request POST 'feedback.php' $owner.Session @{ project_id = $projectId; clip_candidate_id = $candidateId; client_event_id = $eventId; feedback_type = 'candidate_liked'; action = 'liked'; source_surface = 'api_audit' } $owner.Csrf).Status @(409) $null
Check 'preferences.get' (Request GET 'preferences.php' $owner.Session).Status @(200) $null
Check 'preferences.csrf_required' (Request DELETE 'preferences.php' $owner.Session).Status @(403) $null
Check 'preferences.reset_disposable' (Request DELETE 'preferences.php' $owner.Session -Csrf $owner.Csrf).Status @(200) $null

Check 'comments.validation' (Request POST 'comments.php' $owner.Session @{ project_id = $projectId; body = '' } $owner.Csrf).Status @(422) $null
$comment = Request POST 'comments.php' $owner.Session @{ project_id = $projectId; body = 'Automated local API audit note.'; timeline_ms = 500 } $owner.Csrf
Check 'comments.create' $comment.Status @(201) $comment.Json.project_comment_id
Check 'comments.get' (Request GET "comments.php?project_id=$projectId" $owner.Session).Status @(200) $null
Check 'comments.cross_user' (Request GET "comments.php?project_id=$projectId" $outsider.Session).Status @(404) $null
Check 'comments.resolve' (Request PATCH 'comments.php' $owner.Session @{ comment_id = $comment.Json.project_comment_id; resolved = $true } $owner.Csrf).Status @(200) $null
Check 'comments.resolve.cross_user' (Request PATCH 'comments.php' $outsider.Session @{ comment_id = $comment.Json.project_comment_id; resolved = $true } $outsider.Csrf).Status @(404) $null

Check 'approvals.nonmember_reviewer' (Request POST 'approvals.php' $owner.Session @{ project_id = $projectId; reviewer_user_id = $outsider.UserId } $owner.Csrf).Status @(403) $null
$approval = Request POST 'approvals.php' $owner.Session @{ project_id = $projectId; reviewer_user_id = $reviewer.UserId } $owner.Csrf
Check 'approvals.create' $approval.Status @(201) $approval.Json.approval_request_id
Check 'approvals.get.reviewer' (Request GET "approvals.php?project_id=$projectId" $reviewer.Session).Status @(200) $null
Check 'approvals.decide' (Request PATCH 'approvals.php' $reviewer.Session @{ approval_request_id = $approval.Json.approval_request_id; decision = 'approved' } $reviewer.Csrf).Status @(200) $null
Check 'approvals.decide.cross_user' (Request PATCH 'approvals.php' $outsider.Session @{ approval_request_id = $approval.Json.approval_request_id; decision = 'approved' } $outsider.Csrf).Status @(404) $null

$ownerNotifications = Request GET 'notifications.php' $owner.Session
Check 'notifications.get.owner' $ownerNotifications.Status @(200) $ownerNotifications.Json.notifications.Count
Check 'notifications.mark_all' (Request PATCH 'notifications.php' $owner.Session @{} $owner.Csrf).Status @(200) $null
Check 'notifications.get.reviewer' (Request GET 'notifications.php' $reviewer.Session).Status @(200) $null

Check 'edits.get' (Request GET "edits.php?candidate_id=$candidateId" $owner.Session).Status @(200) $null
Check 'edits.cross_user' (Request GET "edits.php?candidate_id=$candidateId" $outsider.Session).Status @(404) $null
Check 'edits.invalid_boundaries' (Request POST 'edits.php' $owner.Session @{ candidate_id = $candidateId; start_ms = 3000; end_ms = 1000 } $owner.Csrf).Status @(422) $null
$editEnd = [Math]::Min(3000,[int]$candidate.duration_ms)
$edit = Request POST 'edits.php' $owner.Session @{ candidate_id = $candidateId; start_ms = 0; end_ms = $editEnd; hook_text = 'A grounded visual preview for the audit.'; captions_enabled = $true; caption_words_per_phrase = 4; caption_style_id = 1; reframe_mode = 'face'; music_asset_id = [int]$music.Json.media_asset_id; music_mix_percent = 25; speech_ducking_enabled = $true; beat_sync_strength = 'high' } $owner.Csrf
if (-not $edit.Json) { Write-Warning "edits.php returned non-JSON content: $($edit.Raw)" }
Check 'edits.queue' $edit.Status @(202) "cues=$($edit.Json.caption_cue_count)"
$renderJob = Poll-Job 'jobs.render.terminal' $owner ([int]$edit.Json.processing_job_id)
$edited = Request GET "edits.php?candidate_id=$candidateId" $owner.Session
Check 'edits.output' $edited.Status @(200) "render=$($edited.Json.edit.render_status),asset=$($edited.Json.edit.output_asset_id)"
if ($edited.Json.edit.output_asset_id) {
    $outputAssetId = [int]$edited.Json.edit.output_asset_id
    $output = Request GET "media.php?id=$outputAssetId" $owner.Session
    Check 'media.rendered_output' $output.Status @(200) $output.Length
}

Check 'account_data.get' (Request GET 'account-data.php' $owner.Session).Status @(200) $null
Check 'deletion.invalid_confirmation_only' (Request POST 'deletion-requests.php' $owner.Session @{ scope = 'account'; confirmation = 'CANCEL' } $owner.Csrf).Status @(422) $null
Check 'projects.get.final' (Request GET 'projects.php' $owner.Session).Status @(200) $null

$summary = [pscustomobject]@{
    total = $results.Count
    passed = @($results | Where-Object pass).Count
    failed = @($results | Where-Object { -not $_.pass }).Count
    project_id = $projectId
    candidate_id = $candidateId
    generation_job_id = [int]$generation.Json.processing_job_id
    render_job_id = [int]$edit.Json.processing_job_id
    output_asset_id = if ($edited.Json.edit.output_asset_id) { [int]$edited.Json.edit.output_asset_id } else { $null }
    results = $results
}
$summary | ConvertTo-Json -Depth 20
