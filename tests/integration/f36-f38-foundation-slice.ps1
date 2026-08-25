param(
    [string]$BaseUrl='http://127.0.0.1/takeclipps/api',
    [string]$Fixture='E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
    [string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f36-f38-specialist-plan-foundation\T3\results.json'
)
$ErrorActionPreference='Stop'
$checks=[System.Collections.Generic.List[object]]::new()
$stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$password="Foundation-$stamp-Only!"
$python='E:\Clip SAAS\worker\.venv\Scripts\python.exe'
$worker='E:\Clip SAAS\worker\takeclipps_worker.py'
$mysql='E:\Xamppp\mysql\bin\mysql.exe'

function Request {
  param([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form)
  $headers=@{Accept='application/json'};if($Csrf){$headers['X-CSRF-Token']=$Csrf}
  $args=@{Uri="$BaseUrl/$Path";Method=$Method;Headers=$headers;SkipHttpErrorCheck=$true}
  if($Session){$args.WebSession=$Session};if($null-ne$Body){$args.ContentType='application/json';$args.Body=($Body|ConvertTo-Json -Depth 40 -Compress)};if($Form){$args.Form=$Form}
  $response=Invoke-WebRequest @args;$json=$null;try{$json=$response.Content|ConvertFrom-Json -Depth 60}catch{}
  [pscustomobject]@{Status=[int]$response.StatusCode;Json=$json;Raw=[string]$response.Content}
}
function Check([string]$Name,[bool]$Pass,[object]$Detail){$checks.Add([pscustomobject]@{name=$Name;pass=$Pass;detail=[string]$Detail})|Out-Null;if($Pass){"PASS $Name"}else{Write-Warning "FAIL $Name :: $Detail"}}
function New-User([string]$Label){$session=[Microsoft.PowerShell.Commands.WebRequestSession]::new();$r=Request POST 'auth/register.php' $session @{email="foundation-$Label-$stamp@takeclipps.test";display_name="Foundation $Label";password=$password} '';Check "auth.$Label" ($r.Status-eq201) $r.Raw;[pscustomobject]@{Session=$session;UserId=[int]$r.Json.user_id;WorkspaceId=[int]$r.Json.workspace_id;Csrf=[string]$r.Json.csrf_token}}
function Proposal([string]$Hook,[bool]$Confirmation=$false){@{schema_version='edit-plan-proposal.v1';actions=@(@{action_type='set_hook_text';scope='clip';parameters=@{hook_text=$Hook};reason='Grounded hook adjustment requested by the user';evidence=@(@{kind='user_instruction';start_ms=0;end_ms=1000;reference='user:editor'} )});preserved_properties=@('boundaries','captions','music','reframe');assumptions=@('The selected clip identity and its source interval remain unchanged');reason='Apply one inspectable hook-text change';confirmation_required=$Confirmation}}

$owner=New-User owner;$outsider=New-User outsider
$upload=Request POST 'uploads.php' $owner.Session $null $owner.Csrf @{video=Get-Item -LiteralPath $Fixture;workspace_id=[string]$owner.WorkspaceId;project_name='F36 F38 foundation';video_name='Exact specialist source';objective='Validate structured specialist foundation';target_platform='YouTube Shorts'}
$projectId=[int]$upload.Json.project_id;$videoId=[int]$upload.Json.video_id
Check 'source.uploaded.with.exact.context' ($upload.Status-eq201-and$projectId-gt0-and$videoId-gt0) $upload.Raw

$pipelineBody=@{project_id=$projectId;video_id=$videoId;request_id="specialist-first-$stamp";target_platform='YouTube Shorts';objective='Foundation mini pipeline';min_duration_ms=1000;max_duration_ms=4000;candidate_count=1;clip_count_mode='fixed';mode='simple'}
$submitted=Request POST 'pipelines.php' $owner.Session $pipelineBody $owner.Csrf;$jobOne=[int]$submitted.Json.processing_job_id
Check 'specialist.pipeline.submitted' ($submitted.Status-eq202-and$submitted.Json.job_type-eq'specialist_pipeline'-and$jobOne-gt0) $submitted.Raw
$workerOne=& $python $worker --once --skip-qwen --job-id $jobOne 2>&1|Out-String;$workerOneExit=$LASTEXITCODE
$pipelineOne=Request GET "pipelines.php?processing_job_id=$jobOne" $owner.Session
$stagesOne=@($pipelineOne.Json.stages)
Check 'mini.pipeline.completed.truthfully.partial' ($workerOneExit-eq0-and$pipelineOne.Status-eq200-and$pipelineOne.Json.job.status_key-eq'succeeded'-and$pipelineOne.Json.pipeline.status-eq'succeeded_partial'-and$pipelineOne.Json.pipeline.evidence_status-eq'partial') $workerOne
Check 'all.typed.specialist.stages.persisted' ($stagesOne.Count-eq11-and@($stagesOne|Where-Object{-not$_.input_schema_version-or-not$_.output_schema_version-or-not$_.component_version-or-not$_.cache_key}).Count-eq0) ($stagesOne|ConvertTo-Json -Depth 8 -Compress)
$diarization=$stagesOne|Where-Object stage_key -eq 'speaker_diarization';$qwen=$stagesOne|Where-Object stage_key -eq 'qwen_synthesis';$qa=$stagesOne|Where-Object stage_key -eq 'qa_handoff'
Check 'optional.failure.visible.and.no.fake.evidence' ($diarization.status-eq'failed'-and$diarization.evidence_status-eq'unavailable'-and$diarization.failure_code-eq'component_unavailable'-and(-not [bool]$diarization.is_required)-and$pipelineOne.Json.qa_handoff.status-eq'needs_review') $diarization.failure_code
Check 'test.model.adapter.explicitly.labeled' ($qwen.component_version-eq'deterministic-test-adapter.v1'-and$qwen.evidence_status-eq'partial'-and$qa.evidence_status-eq'partial') ($qwen|ConvertTo-Json -Compress)

$candidatePayload=Request GET "candidates.php?project_id=$projectId&video_id=$videoId" $owner.Session
$candidate=[int]($candidatePayload.Json.candidates|Select-Object -First 1).clip_candidate_id
$planRow=& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(ep.edit_plan_id,'|',ep.status,'|',ep.video_id,'|',epe.edit_version_id,'|',epe.processing_job_id,'|',JSON_UNQUOTE(JSON_EXTRACT(ep.exact_context,'$.release_snapshot_id'))) FROM edit_plans ep JOIN edit_plan_executions epe ON epe.edit_plan_id=ep.edit_plan_id WHERE ep.clip_candidate_id=$candidate ORDER BY ep.edit_plan_id LIMIT 1"
Check 'pipeline.created.F36.plan.execution.F45.version' ($candidate-gt0-and$planRow-like"*|succeeded|$videoId|*") $planRow

$pipelineBody.request_id="specialist-repeat-$stamp"
$submittedTwo=Request POST 'pipelines.php' $owner.Session $pipelineBody $owner.Csrf;$jobTwo=[int]$submittedTwo.Json.processing_job_id
$workerTwo=& $python $worker --once --skip-qwen --job-id $jobTwo 2>&1|Out-String;$workerTwoExit=$LASTEXITCODE
$pipelineTwo=Request GET "pipelines.php?processing_job_id=$jobTwo" $owner.Session;$stagesTwo=@($pipelineTwo.Json.stages);$cached=@($stagesTwo|Where-Object status -eq 'cached')
$manifestPair=[string](& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(COUNT(DISTINCT rs.manifest_checksum),'|',COUNT(DISTINCT rs.release_snapshot_id)) FROM processing_jobs pj JOIN release_snapshots rs ON rs.release_snapshot_id=pj.release_snapshot_id WHERE pj.processing_job_id IN ($jobOne,$jobTwo)")
Check 'compatible.repeat.reuses.scoped.cache' ($workerTwoExit-eq0-and$cached.Count-ge5-and$manifestPair.Trim()-eq'1|2') "cached=$($cached.Count);lineage=$manifestPair"
$contextLeaks=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM specialist_stage_cache c JOIN projects p ON p.project_id=c.project_id JOIN project_videos pv ON pv.video_id=c.video_id AND pv.project_id=c.project_id WHERE c.workspace_id<>p.workspace_id OR c.media_asset_id<>pv.media_asset_id")
Check 'cache.has.no.cross.context.leaks' ($contextLeaks-eq0) "leaks=$contextLeaks"

$edits=Request GET "edits.php?candidate_id=$candidate" $owner.Session;$parent=[int]$edits.Json.edit.edit_version_id
$createBody=@{action='create';candidate_id=$candidate;expected_parent_edit_version_id=$parent;request_id="plan-create-$stamp";idempotency_key="plan-create-$stamp";proposal=(Proposal 'A verified structured-plan hook' $true);locks=@()}
$created=Request POST 'edit-plans.php' $owner.Session $createBody $owner.Csrf;$planId=[int]$created.Json.plan.edit_plan_id
Check 'preview.is.inspectable.before.confirmation' ($created.Status-eq201-and$created.Json.plan.status-eq'awaiting_confirmation'-and$created.Json.plan.preview.affected_properties-eq'hook_text'-and$created.Json.plan.preview.preserved_properties.Count-eq4) $created.Raw
$beforeConfirmVersions=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidate)")
$unconfirmed=Request POST 'edit-plans.php' $owner.Session @{action='execute';edit_plan_id=$planId;execution_idempotency_key="execute-unconfirmed-$stamp"} $owner.Csrf
$afterConfirmVersions=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidate)")
Check 'confirmation.required.zero.side.effects' ($unconfirmed.Status-eq409-and$unconfirmed.Json.error-eq'confirmation_required'-and$beforeConfirmVersions-eq$afterConfirmVersions) $unconfirmed.Raw
$confirmed=Request POST 'edit-plans.php' $owner.Session @{action='confirm';edit_plan_id=$planId} $owner.Csrf
$executed=Request POST 'edit-plans.php' $owner.Session @{action='execute';edit_plan_id=$planId;execution_idempotency_key="execute-confirmed-$stamp"} $owner.Csrf;$newVersion=[int]$executed.Json.edit_version_id
$replay=Request POST 'edit-plans.php' $owner.Session @{action='execute';edit_plan_id=$planId;execution_idempotency_key="execute-confirmed-$stamp"} $owner.Csrf
$newEdit=Request GET "edits.php?candidate_id=$candidate&version_id=$newVersion" $owner.Session
$newEditDb=[string](& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(source_kind,'|',request_source,'|',actor_type,'|',JSON_UNQUOTE(JSON_EXTRACT(state_snapshot,'$.hook_text'))) FROM edit_versions WHERE edit_version_id=$newVersion")
Check 'confirmed.plan.executes.safe.immutable.edit' ($confirmed.Status-eq200-and$executed.Status-eq202-and$newEdit.Status-eq200-and$newEditDb.Trim()-eq'chat|edit-plan:f36|request|A verified structured-plan hook') "execute=$($executed.Raw);edit=$($newEdit.Raw);db=$newEditDb"
Check 'execution.idempotency.prevents.double.apply' ($replay.Status-eq202-and$replay.Json.idempotent_replay-and[int]$replay.Json.execution.edit_version_id-eq$newVersion) $replay.Raw

$badBaseCount=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_plans WHERE clip_candidate_id=$candidate")
$bad=(Proposal 'Bad hook');$bad.actions[0].action_type='run_shell'
$badResult=Request POST 'edit-plans.php' $owner.Session @{action='create';candidate_id=$candidate;expected_parent_edit_version_id=$newVersion;request_id="plan-bad-$stamp";idempotency_key="plan-bad-$stamp";proposal=$bad;locks=@()} $owner.Csrf
$forged=(Proposal 'Forged hook');$forged.workspace_id=999
$forgedResult=Request POST 'edit-plans.php' $owner.Session @{action='create';candidate_id=$candidate;expected_parent_edit_version_id=$newVersion;request_id="plan-forged-$stamp";idempotency_key="plan-forged-$stamp";proposal=$forged;locks=@()} $owner.Csrf
$badAfterCount=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_plans WHERE clip_candidate_id=$candidate")
Check 'unknown.and.model.identity.fail.closed' ($badResult.Status-eq422-and$forgedResult.Status-eq422-and$badBaseCount-eq$badAfterCount) "bad=$($badResult.Raw);forged=$($forgedResult.Raw)"

$staleA=Request POST 'edit-plans.php' $owner.Session @{action='create';candidate_id=$candidate;expected_parent_edit_version_id=$newVersion;request_id="plan-stale-a-$stamp";idempotency_key="plan-stale-a-$stamp";proposal=(Proposal 'Concurrent plan A');locks=@()} $owner.Csrf
$staleB=Request POST 'edit-plans.php' $owner.Session @{action='create';candidate_id=$candidate;expected_parent_edit_version_id=$newVersion;request_id="plan-stale-b-$stamp";idempotency_key="plan-stale-b-$stamp";proposal=(Proposal 'Concurrent plan B');locks=@()} $owner.Csrf
$winner=Request POST 'edit-plans.php' $owner.Session @{action='execute';edit_plan_id=[int]$staleA.Json.plan.edit_plan_id;execution_idempotency_key="execute-stale-a-$stamp"} $owner.Csrf
$versionsBeforeStale=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidate)")
$loser=Request POST 'edit-plans.php' $owner.Session @{action='execute';edit_plan_id=[int]$staleB.Json.plan.edit_plan_id;execution_idempotency_key="execute-stale-b-$stamp"} $owner.Csrf
$versionsAfterStale=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidate)")
Check 'stale.plan.cannot.overwrite.newer.version' ($winner.Status-eq202-and$loser.Status-eq409-and$loser.Json.error-eq'stale_edit_version'-and$versionsBeforeStale-eq$versionsAfterStale) $loser.Raw

$outsiderPlan=Request GET "edit-plans.php?edit_plan_id=$planId" $outsider.Session
$outsiderPipeline=Request GET "pipelines.php?processing_job_id=$jobOne" $outsider.Session
Check 'authorization.hides.plan.and.pipeline.context' ($outsiderPlan.Status-eq404-and$outsiderPipeline.Status-eq404) "plan=$($outsiderPlan.Status);pipeline=$($outsiderPipeline.Status)"

$actionId=[int](& $mysql -N -B -uroot clip_saas -e "SELECT edit_plan_action_id FROM edit_plan_actions WHERE edit_plan_id=$planId ORDER BY sequence_no LIMIT 1")
$immutableOutput=& $mysql -uroot clip_saas -e "UPDATE edit_plan_actions SET reason='forbidden rewrite' WHERE edit_plan_action_id=$actionId" 2>&1|Out-String;$immutableExit=$LASTEXITCODE
Check 'database.blocks.plan.action.rewrite' ($immutableExit-ne0-and$immutableOutput-like'*immutable*') $immutableOutput

$lineageLeaks=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_plan_executions x JOIN edit_plans ep ON ep.edit_plan_id=x.edit_plan_id JOIN edit_versions ev ON ev.edit_version_id=x.edit_version_id WHERE x.workspace_id<>ep.workspace_id OR ev.project_id<>ep.project_id OR ev.video_id<>ep.video_id OR ev.clip_candidate_id<>ep.clip_candidate_id OR ev.release_snapshot_id<>ep.release_snapshot_id")
Check 'F37.F45.F48.lineage.remains.exact' ($lineageLeaks-eq0) "leaks=$lineageLeaks"

$summary=[pscustomobject]@{run_id='20260824-f36-f38-specialist-plan-foundation';generated_at=(Get-Date).ToUniversalTime().ToString('o');project_id=$projectId;video_id=$videoId;candidate_id=$candidate;pipeline_job_ids=@($jobOne,$jobTwo);edit_plan_id=$planId;edit_version_id=$newVersion;model_adapter='deterministic-test-adapter.v1';passed=($checks|Where-Object pass).Count;failed=($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $EvidencePath)|Out-Null
$summary|ConvertTo-Json -Depth 60|Set-Content -LiteralPath $EvidencePath -Encoding utf8
"RESULT passed=$($summary.passed) failed=$($summary.failed) evidence=$EvidencePath"
if($summary.failed){exit 1};exit 0
