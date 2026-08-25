param(
    [string]$BaseUrl='http://127.0.0.1/takeclipps/api',
    [string]$FixtureVideo='E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
    [string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f58-reliable-job-management\T3\reliable-jobs-results.json'
)
$ErrorActionPreference='Stop'
$checks=[System.Collections.Generic.List[object]]::new(); $stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$password="Reliable-$stamp-Only!"; $python='E:\Clip SAAS\worker\.venv\Scripts\python.exe'; $worker='E:\Clip SAAS\worker\takeclipps_worker.py'; $mysql='E:\Xamppp\mysql\bin\mysql.exe'; $root='E:\Clip SAAS'
function Request { param([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form)
  $headers=@{Accept='application/json'}; if($Csrf){$headers['X-CSRF-Token']=$Csrf}; $args=@{Uri="$BaseUrl/$Path";Method=$Method;Headers=$headers;SkipHttpErrorCheck=$true}; if($Session){$args.WebSession=$Session}; if($null-ne$Body){$args.ContentType='application/json';$args.Body=($Body|ConvertTo-Json -Depth 20 -Compress)}; if($Form){$args.Form=$Form}; $response=Invoke-WebRequest @args; $json=$null; try{$json=$response.Content|ConvertFrom-Json -Depth 40}catch{}; [pscustomobject]@{Status=[int]$response.StatusCode;Json=$json;Raw=[string]$response.Content}
}
function Check([string]$Name,[bool]$Pass,[object]$Detail){$checks.Add([pscustomobject]@{name=$Name;pass=$Pass;detail=[string]$Detail})|Out-Null;if($Pass){"PASS $Name"}else{Write-Warning "FAIL $Name :: $Detail"}}
function New-User([string]$Label){$session=[Microsoft.PowerShell.Commands.WebRequestSession]::new();$r=Request POST 'auth/register.php' $session @{email="jobs-$Label-$stamp@takeclipps.test";display_name="Jobs $Label";password=$password} '';Check "auth.$Label" ($r.Status-eq201) "status=$($r.Status)";[pscustomobject]@{Session=$session;UserId=[int]$r.Json.user_id;WorkspaceId=[int]$r.Json.workspace_id;Csrf=[string]$r.Json.csrf_token}}
function New-Project([object]$user,[string]$name){Request POST 'projects.php' $user.Session @{workspace_id=$user.WorkspaceId;request_id=([guid]::NewGuid().ToString());name=$name;objective='Reliability fixture';target_platform='All platforms'} $user.Csrf}
function New-Job([object]$user,[int]$projectId,[string]$label,[string]$requestId){Request POST 'guidelines.php' $user.Session @{project_id=$projectId;request_id=$requestId;text="Deterministic $label guideline text."} $user.Csrf}
function Upload-Video([object]$user,[int]$projectId){Request POST 'uploads.php' $user.Session $null $user.Csrf @{video=Get-Item -LiteralPath $FixtureVideo;workspace_id=[string]$user.WorkspaceId;project_id=[string]$projectId;video_name='F58 render cancellation source';objective='Reliability fixture';target_platform='YouTube Shorts'}}
function Run-Worker([int]$jobId){$null=& $python $worker --once --skip-qwen --job-id $jobId 2>&1|Out-String; $exit=$LASTEXITCODE; return [int]$exit}
function Claim-Only([int]$jobId){$null=& $python (Join-Path $root 'tests/helpers/claim_job_once.py') $jobId 2>&1|Out-String; $exit=$LASTEXITCODE; return [int]$exit}

$owner=New-User owner; $outsider=New-User outsider; $project=New-Project $owner 'F58 primary'; $projectId=[int]$project.Json.project_id
Check 'project.created' ($project.Status-eq201) "status=$($project.Status);project=$projectId"

$queued=New-Job $owner $projectId 'queued cancel' "cancel-queued-$stamp"; $queuedId=[int]$queued.Json.processing_job_id
$initial=Request GET "jobs.php?id=$queuedId" $owner.Session; $hidden=Request GET "jobs.php?id=$queuedId" $outsider.Session
Check 'reconnect.exact.authorized.context' ($initial.Status-eq200-and[int]$initial.Json.job.project_id-eq$projectId-and$null-eq$initial.Json.job.video_id-and[int]$initial.Json.job.guideline_version_id-eq[int]$queued.Json.guideline_version_id-and$initial.Json.job.status_key-eq'queued'-and$initial.Json.job.available_actions.cancel-and[int]$initial.Json.job.event_count-eq1) $initial.Raw
Check 'outside.workspace.cannot.discover.job' ($hidden.Status-eq404) "status=$($hidden.Status)"
$cancel=Request POST 'jobs.php' $owner.Session @{id=$queuedId;action='cancel';reason='F58 queued cancellation fixture'} $owner.Csrf; $cancelAgain=Request POST 'jobs.php' $owner.Session @{id=$queuedId;action='cancel'} $owner.Csrf
$cancelledRows=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM guideline_versions WHERE guideline_version_id=$([int]$queued.Json.guideline_version_id) AND status='failed' AND error_code='cancelled'")
Check 'queued.cancel.is.immediate.idempotent.and.blocks.document' ($cancel.Status-eq200-and$cancelAgain.Status-eq200-and$cancel.Json.job.status_key-eq'cancelled'-and$cancelledRows-eq1) "first=$($cancel.Status);again=$($cancelAgain.Status);guideline=$cancelledRows"

$uploaded=Upload-Video $owner $projectId; $renderVideoId=[int]$uploaded.Json.video_id
$renderFixtureId=[int](& $mysql -N -B -uroot clip_saas -e "INSERT INTO processing_jobs(project_id,video_id,job_type_id,job_status_id,requested_by_user_id,request_id,context_schema_version,stage_key,input_config) SELECT $projectId,$renderVideoId,jt.job_type_id,js.job_status_id,$($owner.UserId),'render-cancel-$stamp','context-envelope.v1','queued',JSON_OBJECT('fixture','terminal-cancel-no-render') FROM job_types jt CROSS JOIN job_statuses js WHERE jt.type_key='render' AND js.status_key='queued'; SELECT LAST_INSERT_ID()")
$renderCancel=Request POST 'jobs.php' $owner.Session @{id=$renderFixtureId;action='cancel';reason='F58 terminal render cancellation fixture'} $owner.Csrf; $renderWorker=Run-Worker $renderFixtureId
$renderArtifacts=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM render_outputs ro JOIN render_jobs rj ON rj.render_job_id=ro.render_job_id WHERE rj.processing_job_id=$renderFixtureId")
$publicationArtifacts=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM publication_jobs pj JOIN render_outputs ro ON ro.render_output_id=pj.render_output_id JOIN render_jobs rj ON rj.render_job_id=ro.render_job_id WHERE rj.processing_job_id=$renderFixtureId")
Check 'terminal.cancel.cannot.render.or.publish' ($uploaded.Status-eq201-and$renderCancel.Status-eq200-and$renderCancel.Json.job.status_key-eq'cancelled'-and$renderWorker-eq1-and$renderArtifacts-eq0-and$publicationArtifacts-eq0) "upload=$($uploaded.Status);cancel=$($renderCancel.Json.job.status_key);worker=$renderWorker;renders=$renderArtifacts;publications=$publicationArtifacts"

$running=New-Job $owner $projectId 'running cancel' "cancel-running-$stamp"; $runningId=[int]$running.Json.processing_job_id; $claimExit=Claim-Only $runningId
$cancelRequest=Request POST 'jobs.php' $owner.Session @{id=$runningId;action='cancel';reason='F58 cooperative cancellation fixture'} $owner.Csrf
$ack=& $python (Join-Path $root 'tests/helpers/acknowledge_cancel.py') $runningId 2>&1|Out-String; $ackExit=$LASTEXITCODE; $afterAck=Request GET "jobs.php?id=$runningId" $owner.Session
$attemptCancelled=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM job_attempts WHERE processing_job_id=$runningId AND outcome='cancelled'")
Check 'running.cancel.is.cooperative.and.lease.guarded' ($claimExit-eq0-and$cancelRequest.Status-eq200-and$cancelRequest.Json.job.status_key-eq'running'-and$cancelRequest.Json.job.cancel_requested_at-and$ackExit-eq0-and$afterAck.Json.job.status_key-eq'cancelled'-and$attemptCancelled-eq1) "claim=$claimExit;request=$($cancelRequest.Json.job.status_key);ack=$ackExit;final=$($afterAck.Json.job.status_key);attempt=$attemptCancelled"

$recovery=New-Job $owner $projectId 'interruption recovery' "recovery-$stamp"; $recoveryId=[int]$recovery.Json.processing_job_id; $firstClaim=Claim-Only $recoveryId
& $mysql -uroot clip_saas -e "UPDATE processing_jobs SET lease_expires_at=DATE_SUB(UTC_TIMESTAMP(3),INTERVAL 1 SECOND) WHERE processing_job_id=$recoveryId" | Out-Null
$recoveredExit=Run-Worker $recoveryId; $recovered=Request GET "jobs.php?id=$recoveryId" $owner.Session
$attemptAudit=& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(COUNT(*),'|',SUM(outcome='interrupted'),'|',SUM(outcome='succeeded')) FROM job_attempts WHERE processing_job_id=$recoveryId"
Check 'interruption.reclaims.and.resumes.with.audit' ($firstClaim-eq0-and$recoveredExit-eq0-and$recovered.Json.job.status_key-eq'succeeded'-and[int]$recovered.Json.job.attempts-eq2-and$attemptAudit-eq'2|1|1'-and$recovered.Json.job.checkpoint_data.schema_version-eq'job-checkpoint.v1') "claim=$firstClaim;worker=$recoveredExit;status=$($recovered.Json.job.status_key);attempts=$attemptAudit"

$retry=New-Job $owner $projectId 'automatic retry' "retry-$stamp"; $retryId=[int]$retry.Json.processing_job_id; $retryClaim=Claim-Only $retryId
$failure=& $python (Join-Path $root 'tests/helpers/fail_claimed_job.py') $retryId 2>&1|Out-String; $failureExit=$LASTEXITCODE; $retryWait=Request GET "jobs.php?id=$retryId" $owner.Session
$dueFuture=[int](& $mysql -N -B -uroot clip_saas -e "SELECT next_attempt_at>UTC_TIMESTAMP(3) FROM processing_jobs WHERE processing_job_id=$retryId")
Check 'transient.failure.schedules.deterministic.backoff' ($retryClaim-eq0-and$failureExit-eq0-and$retryWait.Json.job.status_key-eq'queued'-and$retryWait.Json.job.stage_key-eq'retry_wait'-and$dueFuture-eq1) "claim=$retryClaim;failure=$failureExit;status=$($retryWait.Json.job.status_key);stage=$($retryWait.Json.job.stage_key);future=$dueFuture"
& $mysql -uroot clip_saas -e "UPDATE processing_jobs SET next_attempt_at=UTC_TIMESTAMP(3) WHERE processing_job_id=$retryId" | Out-Null; $retryRun=Run-Worker $retryId; $retryDone=Request GET "jobs.php?id=$retryId" $owner.Session
Check 'automatic.retry.resumes.to.success' ($retryRun-eq0-and$retryDone.Json.job.status_key-eq'succeeded'-and[int]$retryDone.Json.job.attempts-eq2) "worker=$retryRun;status=$($retryDone.Json.job.status_key);attempts=$($retryDone.Json.job.attempts)"

$dead=New-Job $owner $projectId 'dead letter' "dead-$stamp"; $deadId=[int]$dead.Json.processing_job_id; $deadClaim=Claim-Only $deadId; & $mysql -uroot clip_saas -e "UPDATE processing_jobs SET max_attempts=1 WHERE processing_job_id=$deadId" | Out-Null
$deadFailure=& $python (Join-Path $root 'tests/helpers/fail_claimed_job.py') $deadId 2>&1|Out-String; $deadExit=$LASTEXITCODE; $deadJob=Request GET "jobs.php?id=$deadId" $owner.Session
Check 'attempt.exhaustion.routes.dead.letter' ($deadClaim-eq0-and$deadExit-eq0-and$deadJob.Json.job.status_key-eq'dead_lettered'-and$deadJob.Json.job.dead_lettered_at-and-not$deadJob.Json.job.available_actions.retry) "claim=$deadClaim;fail=$deadExit;status=$($deadJob.Json.job.status_key)"

$concurrent=New-Job $owner $projectId 'concurrent claim' "concurrent-$stamp"; $concurrentId=[int]$concurrent.Json.processing_job_id
$claimScript={param($python,$helper,$jobId);$raw=& $python $helper $jobId 2>&1|Out-String;[pscustomobject]@{exit=$LASTEXITCODE;raw=$raw}}
$claimJobs=@(Start-Job -ScriptBlock $claimScript -ArgumentList $python,(Join-Path $root 'tests/helpers/claim_job_once.py'),$concurrentId;Start-Job -ScriptBlock $claimScript -ArgumentList $python,(Join-Path $root 'tests/helpers/claim_job_once.py'),$concurrentId);$claimJobs|Wait-Job|Out-Null;$claimResults=@($claimJobs|Receive-Job);$claimJobs|Remove-Job
$claimCount=@($claimResults|Where-Object { $_.exit -eq 0 }).Count; $attemptCount=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM job_attempts WHERE processing_job_id=$concurrentId")
Check 'concurrent.claim.is.single.owner' ($claimCount-eq1-and$attemptCount-eq1) "claims=$claimCount;attemptRows=$attemptCount;exits=$(@($claimResults.exit)-join',')"
& $mysql -uroot clip_saas -e "UPDATE processing_jobs SET lease_expires_at=DATE_SUB(UTC_TIMESTAMP(3),INTERVAL 1 SECOND) WHERE processing_job_id=$concurrentId" | Out-Null; $concurrentRecovery=Run-Worker $concurrentId
Check 'concurrent.claimed.job.remains.recoverable' ($concurrentRecovery-eq0) "worker=$concurrentRecovery"

$viewerJob=New-Job $owner $projectId 'viewer authorization' "viewer-$stamp"; $viewerJobId=[int]$viewerJob.Json.processing_job_id
$viewerRole=[int](& $mysql -N -B -uroot clip_saas -e "SELECT role_id FROM roles WHERE role_key='viewer'"); & $mysql -uroot clip_saas -e "INSERT INTO workspace_members(workspace_id,user_id,role_id) VALUES($($owner.WorkspaceId),$($outsider.UserId),$viewerRole)" | Out-Null
$viewerGet=Request GET "jobs.php?id=$viewerJobId" $outsider.Session; $viewerCancel=Request POST 'jobs.php' $outsider.Session @{id=$viewerJobId;action='cancel'} $outsider.Csrf
Check 'viewer.can.reconnect.but.cannot.mutate' ($viewerGet.Status-eq200-and-not$viewerGet.Json.job.available_actions.cancel-and$viewerCancel.Status-eq403) "get=$($viewerGet.Status);cancel=$($viewerCancel.Status)"
$cleanup=Request POST 'jobs.php' $owner.Session @{id=$viewerJobId;action='cancel'} $owner.Csrf

$policyRows=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM job_stage_policies jsp JOIN job_types jt ON jt.job_type_id=jsp.job_type_id WHERE jt.type_key IN ('generate','render','guideline_extract') AND jsp.policy_version='job-policy.v1' AND JSON_VALID(jsp.resource_limits)")
$badActive=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM processing_jobs j JOIN job_statuses s ON s.job_status_id=j.job_status_id WHERE s.is_terminal=TRUE AND (j.lease_token IS NOT NULL OR j.worker_id IS NOT NULL)")
$nonMonotonic=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM job_events WHERE progress_percent<0 OR progress_percent>100")
Check 'policy.resource.terminal.invariants' ($policyRows-eq24-and$badActive-eq0-and$nonMonotonic-eq0) "policies=$policyRows;terminalLeases=$badActive;badProgress=$nonMonotonic"

$summary=[pscustomobject]@{run_id='20260824-f58-reliable-job-management';generated_at=(Get-Date).ToUniversalTime().ToString('o');project_id=$projectId;passed=($checks|Where-Object pass).Count;failed=($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$summary|ConvertTo-Json -Depth 30|Set-Content -LiteralPath $EvidencePath -Encoding utf8; "RESULT passed=$($summary.passed) failed=$($summary.failed) evidence=$EvidencePath"; if($summary.failed){exit 1};exit 0
