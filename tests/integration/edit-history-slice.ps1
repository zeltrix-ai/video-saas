param(
    [string]$BaseUrl='http://127.0.0.1/takeclipps/api',
    [string]$FixtureA='E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
    [string]$FixtureB='E:\Clip SAAS\qa\runs\2026-08-23-full-site-test\fixtures\upload-test.mp4',
    [string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f45-edit-history-undo\T3\results.json'
)
$ErrorActionPreference='Stop'
$checks=[System.Collections.Generic.List[object]]::new(); $stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$password="History-$stamp-Only!"; $python='E:\Clip SAAS\worker\.venv\Scripts\python.exe'; $worker='E:\Clip SAAS\worker\takeclipps_worker.py'; $php='E:\Xamppp\php\php.exe'; $mysql='E:\Xamppp\mysql\bin\mysql.exe'
function Request { param([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form)
  $headers=@{Accept='application/json'}; if($Csrf){$headers['X-CSRF-Token']=$Csrf}; $args=@{Uri="$BaseUrl/$Path";Method=$Method;Headers=$headers;SkipHttpErrorCheck=$true}; if($Session){$args.WebSession=$Session}; if($null-ne$Body){$args.ContentType='application/json';$args.Body=($Body|ConvertTo-Json -Depth 30 -Compress)}; if($Form){$args.Form=$Form}; $response=Invoke-WebRequest @args; $json=$null; try{$json=$response.Content|ConvertFrom-Json -Depth 50}catch{}; [pscustomobject]@{Status=[int]$response.StatusCode;Json=$json;Raw=[string]$response.Content}
}
function Check([string]$Name,[bool]$Pass,[object]$Detail){$checks.Add([pscustomobject]@{name=$Name;pass=$Pass;detail=[string]$Detail})|Out-Null;if($Pass){"PASS $Name"}else{Write-Warning "FAIL $Name :: $Detail"}}
function New-User([string]$Label){$session=[Microsoft.PowerShell.Commands.WebRequestSession]::new();$r=Request POST 'auth/register.php' $session @{email="history-$Label-$stamp@takeclipps.test";display_name="History $Label";password=$password} '';Check "auth.$Label" ($r.Status-eq201) $r.Raw;[pscustomobject]@{Session=$session;UserId=[int]$r.Json.user_id;WorkspaceId=[int]$r.Json.workspace_id;Csrf=[string]$r.Json.csrf_token}}
function Upload([object]$User,[string]$Path,[string]$Name,[int]$ProjectId=0){$form=@{video=Get-Item -LiteralPath $Path;workspace_id=[string]$User.WorkspaceId;project_name='F45 history project';video_name=$Name;objective='Edit history QA';target_platform='YouTube Shorts'};if($ProjectId){$form.project_id=[string]$ProjectId};Request POST 'uploads.php' $User.Session $null $User.Csrf $form}
function Generate([object]$User,[int]$ProjectId,[int]$VideoId,[string]$RequestId){$r=Request POST 'generations.php' $User.Session @{project_id=$ProjectId;video_id=$VideoId;request_id=$RequestId;target_platform='YouTube Shorts';objective='Edit history QA';min_duration_ms=1000;max_duration_ms=5000;candidate_count=1;clip_count_mode='fixed';mode='simple'} $User.Csrf;if($r.Status-eq202){$null=& $python $worker --once --skip-qwen --job-id ([int]$r.Json.processing_job_id) 2>&1|Out-String};$r}
function EditBody([int]$CandidateId,[int]$VideoId,[int]$Parent,[string]$RequestId,[string]$Hook){@{action='commit';candidate_id=$CandidateId;video_id=$VideoId;expected_parent_edit_version_id=$Parent;request_id=$RequestId;start_ms=0;end_ms=1000;hook_text=$Hook;captions_enabled=$false;caption_style_id=1;caption_placement='auto';source_text_policy='auto';caption_cues=@();caption_overrides=@();reframe_mode='auto';music_asset_id=$null;music_mix_percent=20;speech_ducking_enabled=$true;beat_sync_strength='balanced'}}

$owner=New-User owner; $outsider=New-User outsider
$first=Upload $owner $FixtureA 'History source A'; $projectId=[int]$first.Json.project_id; $videoA=[int]$first.Json.video_id
$second=Upload $owner $FixtureB 'History source B' $projectId; $videoB=[int]$second.Json.video_id
Check 'two.video.context.created' ($first.Status-eq201-and$second.Status-eq201-and$videoA-ne$videoB) "first=$($first.Status);second=$($second.Status)"
$generationA=Generate $owner $projectId $videoA "history-gen-a-$stamp"; $generationB=Generate $owner $projectId $videoB "history-gen-b-$stamp"
$candidatePayloadA=Request GET "candidates.php?project_id=$projectId&video_id=$videoA" $owner.Session; $candidatePayloadB=Request GET "candidates.php?project_id=$projectId&video_id=$videoB" $owner.Session
$candidateA=[int]($candidatePayloadA.Json.candidates|Select-Object -First 1).clip_candidate_id; $candidateB=[int]($candidatePayloadB.Json.candidates|Select-Object -First 1).clip_candidate_id
Check 'regeneration.produced.two.exact.clips' ($generationA.Status-eq202-and$generationB.Status-eq202-and$candidateA-gt0-and$candidateB-gt0) "a=$candidateA;b=$candidateB"

$rootPayload=Request GET "edits.php?candidate_id=$candidateA" $owner.Session; $root=[int]$rootPayload.Json.edit.edit_version_id
$rootDb=& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(source_kind,'|',actor_type,'|',request_source,'|',workspace_id,'|',project_id,'|',video_id,'|',clip_candidate_id,'|',context_schema_version,'|',LENGTH(version_checksum),'|',(parent_edit_version_id IS NULL)) FROM edit_versions WHERE edit_version_id=$root"
Check 'regeneration.root.complete.lineage' ($rootPayload.Status-eq200-and$rootPayload.Json.history.Count-eq1-and$rootDb-like'regeneration|request|worker:generation*|context-envelope.v1|64|1') $rootDb

$draftBody=EditBody $candidateA $videoA $root "history-draft-$stamp" 'Draft only hook'; $draftBody.action='save_draft'
$versionCountBefore=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA)")
$draft=Request POST 'edits.php' $owner.Session $draftBody $owner.Csrf
$versionCountAfter=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA)")
Check 'autosave.draft.not.committed' ($draft.Status-eq200-and-not$draft.Json.committed-and$versionCountBefore-eq$versionCountAfter) "status=$($draft.Status);before=$versionCountBefore;after=$versionCountAfter"

$manualOneRequest="history-manual-one-$stamp"; $manualOneBody=EditBody $candidateA $videoA $root $manualOneRequest 'Manual version one'
$manualOne=Request POST 'edits.php' $owner.Session $manualOneBody $owner.Csrf; $v2=[int]$manualOne.Json.edit_version_id
$manualReplay=Request POST 'edits.php' $owner.Session $manualOneBody $owner.Csrf
Check 'manual.commit.parent.actor.and.idempotency' ($manualOne.Status-eq202-and[int]$manualOne.Json.parent_edit_version_id-eq$root-and$manualOne.Json.source_kind-eq'manual'-and$manualReplay.Status-eq200-and[int]$manualReplay.Json.edit_version_id-eq$v2-and$manualReplay.Json.idempotent_replay) $manualReplay.Raw

$manualTwo=Request POST 'edits.php' $owner.Session (EditBody $candidateA $videoA $v2 "history-manual-two-$stamp" 'Manual version two') $owner.Csrf; $v3=[int]$manualTwo.Json.edit_version_id
$cookie=$owner.Session.Cookies.GetCookies($BaseUrl)|Where-Object Name -eq 'takeclipps_session'|Select-Object -First 1
$raceScript={param($uri,$cookieValue,$csrf,$body);$headers=@{Accept='application/json';'X-CSRF-Token'=$csrf;Cookie="takeclipps_session=$cookieValue"};$response=Invoke-WebRequest -Uri $uri -Method POST -Headers $headers -ContentType 'application/json' -Body $body -SkipHttpErrorCheck;[pscustomobject]@{status=[int]$response.StatusCode;raw=[string]$response.Content}}
$raceBodies=@((EditBody $candidateA $videoA $v3 "history-race-a-$stamp" 'Concurrent edit A'),(EditBody $candidateA $videoA $v3 "history-race-b-$stamp" 'Concurrent edit B'))|ForEach-Object{$_|ConvertTo-Json -Depth 30 -Compress}
$raceJobs=@(Start-Job -ScriptBlock $raceScript -ArgumentList "$BaseUrl/edits.php",$cookie.Value,$owner.Csrf,$raceBodies[0];Start-Job -ScriptBlock $raceScript -ArgumentList "$BaseUrl/edits.php",$cookie.Value,$owner.Csrf,$raceBodies[1]);$raceJobs|Wait-Job|Out-Null;$raceResults=@($raceJobs|Receive-Job);$raceJobs|Remove-Job
$raceSuccess=$raceResults|Where-Object status -eq 202|Select-Object -First 1; $raceConflict=$raceResults|Where-Object status -eq 409|Select-Object -First 1; $raceJson=$raceSuccess.raw|ConvertFrom-Json -Depth 30; $raceVersion=[int]$raceJson.edit_version_id
Check 'concurrent.same.parent.single.winner' (@($raceResults|Where-Object status -eq 202).Count-eq1-and@($raceResults|Where-Object status -eq 409).Count-eq1-and$raceVersion-gt$v3) ($raceResults|ConvertTo-Json -Compress)
$versionsBeforeStale=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA)")
$jobsBeforeStale=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM render_jobs WHERE edit_version_id IN (SELECT edit_version_id FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA))")
$stale=Request POST 'edits.php' $owner.Session (EditBody $candidateA $videoA $v3 "history-stale-$stamp" 'Stale overwrite') $owner.Csrf
$versionsAfterStale=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA)")
$jobsAfterStale=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM render_jobs WHERE edit_version_id IN (SELECT edit_version_id FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA))")
Check 'stale.parent.zero.side.effects' ($stale.Status-eq409-and$stale.Json.error-eq'stale_edit_version'-and$versionsBeforeStale-eq$versionsAfterStale-and$jobsBeforeStale-eq$jobsAfterStale) $stale.Raw

$undo=Request POST 'edits.php' $owner.Session @{action='undo';candidate_id=$candidateA;video_id=$videoA;expected_parent_edit_version_id=$raceVersion;target_edit_version_id=$root;request_id="history-undo-$stamp"} $owner.Csrf; $v4=[int]$undo.Json.edit_version_id
$undoUndo=Request POST 'edits.php' $owner.Session @{action='undo';candidate_id=$candidateA;video_id=$videoA;expected_parent_edit_version_id=$v4;target_edit_version_id=$raceVersion;request_id="history-undo-undo-$stamp"} $owner.Csrf; $v5=[int]$undoUndo.Json.edit_version_id
$rootState=(Request GET "edits.php?candidate_id=$candidateA&version_id=$root" $owner.Session).Json.edit.state_snapshot
$undoState=(Request GET "edits.php?candidate_id=$candidateA&version_id=$v4" $owner.Session).Json.edit.state_snapshot
$manualTwoState=(Request GET "edits.php?candidate_id=$candidateA&version_id=$raceVersion" $owner.Session).Json.edit.state_snapshot
$undoUndoState=(Request GET "edits.php?candidate_id=$candidateA&version_id=$v5" $owner.Session).Json.edit.state_snapshot
Check 'undo.append.only.restores.expected.state' ($undo.Status-eq202-and$undo.Json.source_kind-eq'undo'-and[int]$undo.Json.parent_edit_version_id-eq$raceVersion-and[int]$undo.Json.restored_from_edit_version_id-eq$root-and$undoState.hook_text-eq$rootState.hook_text) $undo.Raw
Check 'undo.is.undoable' ($undoUndo.Status-eq202-and[int]$undoUndo.Json.parent_edit_version_id-eq$v4-and$undoUndoState.hook_text-eq$manualTwoState.hook_text) $undoUndo.Raw

$repairRaw=& $php 'tests/helpers/commit_repair_version.php' $candidateA $owner.UserId $v5 "history-repair-$stamp" 2>&1|Out-String; $repairExit=$LASTEXITCODE; $repair=$null; try{$repair=$repairRaw|ConvertFrom-Json -Depth 30}catch{}; $v6=[int]$repair.edit_version_id
$afterRepair=Request GET "edits.php?candidate_id=$candidateA" $owner.Session
$repairRow=$afterRepair.Json.history|Where-Object { [int]$_.edit_version_id-eq$v6 }
Check 'repair.version.distinct.and.audited' ($repairExit-eq0-and$repairRow.source_kind-eq'repair'-and$repairRow.actor_type-eq'system'-and[int]$repairRow.qa_reference_count-eq1) $repairRaw
$chatRaw=& $php 'tests/helpers/commit_chat_version.php' $candidateA $owner.UserId $v6 "history-chat-$stamp" 2>&1|Out-String; $chatExit=$LASTEXITCODE; $chat=$null; try{$chat=$chatRaw|ConvertFrom-Json -Depth 30}catch{}; $v7=[int]$chat.edit_version_id
$afterChat=Request GET "edits.php?candidate_id=$candidateA" $owner.Session; $chatRow=$afterChat.Json.history|Where-Object{[int]$_.edit_version_id-eq$v7}
Check 'chat.version.trusted.distinct.and.locked' ($chatExit-eq0-and$chatRow.source_kind-eq'chat'-and$chatRow.actor_type-eq'request'-and@($chatRow.locks_snapshot)-contains'captions'-and@($chatRow.locks_snapshot)-contains'music') $chatRaw
$restore=Request POST 'edits.php' $owner.Session @{action='restore';candidate_id=$candidateA;video_id=$videoA;expected_parent_edit_version_id=$v7;target_edit_version_id=$root;request_id="history-restore-$stamp"} $owner.Csrf; $v8=[int]$restore.Json.edit_version_id
$restoreState=(Request GET "edits.php?candidate_id=$candidateA&version_id=$v8" $owner.Session).Json.edit.state_snapshot
Check 'restore.is.append.only.checkpoint' ($restore.Status-eq202-and$restore.Json.source_kind-eq'restore'-and[int]$restore.Json.parent_edit_version_id-eq$v7-and[int]$restore.Json.restored_from_edit_version_id-eq$root-and$restoreState.hook_text-eq$rootState.hook_text) $restore.Raw
$forged=EditBody $candidateA $videoA $v8 "history-forged-$stamp" 'Forged repair'; $forged.source_kind='repair'; $forgedResult=Request POST 'edits.php' $owner.Session $forged $owner.Csrf
Check 'public.model.source.cannot.forge.repair' ($forgedResult.Status-eq422-and$forgedResult.Json.error-eq'untrusted_context_field') $forgedResult.Raw

$outsiderRead=Request GET "edits.php?candidate_id=$candidateA" $outsider.Session
$crossVideo=Request GET "edits.php?candidate_id=$candidateB&version_id=$v8" $owner.Session
Check 'outside.workspace.version.hidden' ($outsiderRead.Status-eq404) $outsiderRead.Raw
Check 'cross.video.version.rejected' ($crossVideo.Status-eq409) $crossVideo.Raw

$orphans=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions ev LEFT JOIN edit_versions parent ON parent.edit_version_id=ev.parent_edit_version_id AND parent.edit_id=ev.edit_id WHERE ev.parent_edit_version_id IS NOT NULL AND parent.edit_version_id IS NULL")
$contextLeaks=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions ev JOIN edits e ON e.edit_id=ev.edit_id JOIN projects p ON p.project_id=e.project_id LEFT JOIN generation_runs gr ON gr.generation_run_id=ev.generation_run_id WHERE ev.workspace_id<>p.workspace_id OR ev.project_id<>e.project_id OR ev.video_id<>e.video_id OR ev.clip_candidate_id<>e.clip_candidate_id OR (ev.generation_run_id IS NOT NULL AND (gr.project_id<>ev.project_id OR gr.video_id<>ev.video_id))")
$rootCount=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_versions WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA) AND parent_edit_version_id IS NULL")
$draftRows=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM edit_drafts WHERE edit_id=(SELECT edit_id FROM edits WHERE clip_candidate_id=$candidateA)")
Check 'graph.context.and.draft.invariants' ($orphans-eq0-and$contextLeaks-eq0-and$rootCount-eq1-and$draftRows-eq0) "orphans=$orphans;leaks=$contextLeaks;roots=$rootCount;drafts=$draftRows"

$immutableOutput=& $mysql -uroot clip_saas -e "UPDATE edit_versions SET change_summary='forbidden rewrite' WHERE edit_version_id=$v8" 2>&1|Out-String; $immutableExit=$LASTEXITCODE
Check 'database.blocks.history.rewrite' ($immutableExit-ne0-and$immutableOutput-like'*immutable*') $immutableOutput

$summary=[pscustomobject]@{run_id='20260824-f45-edit-history-undo';generated_at=(Get-Date).ToUniversalTime().ToString('o');project_id=$projectId;video_ids=@($videoA,$videoB);candidate_ids=@($candidateA,$candidateB);version_ids=@($root,$v2,$v3,$raceVersion,$v4,$v5,$v6,$v7,$v8);passed=($checks|Where-Object pass).Count;failed=($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$directory=Split-Path -Parent $EvidencePath; New-Item -ItemType Directory -Force -Path $directory|Out-Null; $summary|ConvertTo-Json -Depth 40|Set-Content -LiteralPath $EvidencePath -Encoding utf8
"RESULT passed=$($summary.passed) failed=$($summary.failed) evidence=$EvidencePath"; if($summary.failed){exit 1};exit 0
