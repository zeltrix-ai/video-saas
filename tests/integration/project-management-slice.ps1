param(
    [string]$BaseUrl='http://127.0.0.1/takeclipps/api',
    [string]$FixtureA='E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
    [string]$FixtureB='E:\Clip SAAS\qa\runs\2026-08-23-full-site-test\fixtures\upload-test.mp4',
    [string]$FixtureC='E:\Clip SAAS\qa\runs\20260823-confirmed-problem-fixes\artifacts\shopify-first-15s.mp4',
    [string]$InvalidFixture='E:\Clip SAAS\tests\fixtures\invalid-video.mp4',
    [string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f01-f02-f03-project-management\t3-api-results.json'
)
$ErrorActionPreference='Stop'; $checks=[System.Collections.Generic.List[object]]::new(); $stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); $password="Project-$stamp-Only!"
function Request { param([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form)
  $headers=@{Accept='application/json'}; if($Csrf){$headers['X-CSRF-Token']=$Csrf}; $args=@{Uri="$BaseUrl/$Path";Method=$Method;Headers=$headers;SkipHttpErrorCheck=$true}; if($Session){$args.WebSession=$Session}; if($null-ne$Body){$args.ContentType='application/json';$args.Body=($Body|ConvertTo-Json -Depth 20 -Compress)}; if($Form){$args.Form=$Form}; $response=Invoke-WebRequest @args; $json=$null; try{$json=$response.Content|ConvertFrom-Json -Depth 40}catch{}; [pscustomobject]@{Status=[int]$response.StatusCode;Json=$json;Raw=[string]$response.Content}
}
function Check([string]$Name,[bool]$Pass,[object]$Detail){$checks.Add([pscustomobject]@{name=$Name;pass=$Pass;detail=[string]$Detail})|Out-Null;if($Pass){"PASS $Name"}else{Write-Warning "FAIL $Name :: $Detail"}}
function New-User([string]$Label){$session=[Microsoft.PowerShell.Commands.WebRequestSession]::new();$r=Request POST 'auth/register.php' $session @{email="project-$Label-$stamp@takeclipps.test";display_name="Project $Label";password=$password};Check "auth.$Label" ($r.Status-eq201) "status=$($r.Status)";[pscustomobject]@{Session=$session;UserId=[int]$r.Json.user_id;WorkspaceId=[int]$r.Json.workspace_id;Csrf=[string]$r.Json.csrf_token}}
function Upload([object]$User,[string]$Path,[string]$Name,[int]$ProjectId,[string]$RequestId){$form=@{video=Get-Item -LiteralPath $Path;workspace_id=[string]$User.WorkspaceId;project_name='Project management slice';video_name=$Name;objective='Grow reach';target_platform='All platforms';request_id=$RequestId};if($ProjectId){$form.project_id=[string]$ProjectId};Request POST 'uploads.php' $User.Session $null $User.Csrf $form}

$owner=New-User owner; $outsider=New-User outsider
$createId="empty-project-$stamp"; $createBody=@{workspace_id=$owner.WorkspaceId;request_id=$createId;name='Empty project acceptance';objective='Grow reach';target_platform='All platforms'}
$empty=Request POST 'projects.php' $owner.Session $createBody $owner.Csrf; $emptyReplay=Request POST 'projects.php' $owner.Session $createBody $owner.Csrf; $projectId=[int]$empty.Json.project_id
Check 'empty.project.created' ($empty.Status-eq201-and$projectId-gt0) "status=$($empty.Status);project=$projectId"
Check 'empty.project.idempotent' ($emptyReplay.Status-eq200-and[int]$emptyReplay.Json.project_id-eq$projectId-and$emptyReplay.Json.idempotent_replay) "status=$($emptyReplay.Status);project=$($emptyReplay.Json.project_id)"
$emptyVideos=Request GET "videos.php?project_id=$projectId" $owner.Session; Check 'empty.project.has.zero.videos' ($emptyVideos.Status-eq200-and@($emptyVideos.Json.videos).Count-eq0) "count=$(@($emptyVideos.Json.videos).Count)"
$outsideSettings=Request GET "project-settings.php?project_id=$projectId" $outsider.Session; Check 'project.settings.authorization' ($outsideSettings.Status-eq404) "status=$($outsideSettings.Status)"

$bad=Request POST 'uploads.php' $owner.Session $null $owner.Csrf @{video=Get-Item $InvalidFixture;workspace_id=[string]$owner.WorkspaceId;project_id=[string]$projectId;request_id="invalid-upload-$stamp";video_name='Not video'}
$afterBad=Request GET "videos.php?project_id=$projectId" $owner.Session; Check 'malformed.upload.safe.failure' ($bad.Status-eq422-and$bad.Json.error-eq'invalid_video'-and@($afterBad.Json.videos).Count-eq0) "status=$($bad.Status);error=$($bad.Json.error);videos=$(@($afterBad.Json.videos).Count)"

$uploadAId="upload-a-$stamp"; $a=Upload $owner $FixtureA 'A scene silence' $projectId $uploadAId; $aReplay=Upload $owner $FixtureA 'A scene silence' $projectId $uploadAId
$b=Upload $owner $FixtureB 'B exact override target' $projectId "upload-b-$stamp"; $c=Upload $owner $FixtureC 'C sibling source' $projectId "upload-c-$stamp"
$videoA,$videoB,$videoC=[int]$a.Json.video_id,[int]$b.Json.video_id,[int]$c.Json.video_id
Check 'upload.first.into.empty.project' ($a.Status-eq201-and[int]$a.Json.project_id-eq$projectId) "status=$($a.Status);video=$videoA"
Check 'upload.completed.idempotent' ($aReplay.Status-eq200-and[int]$aReplay.Json.video_id-eq$videoA-and[int]$aReplay.Json.media_asset_id-eq[int]$a.Json.media_asset_id-and$aReplay.Json.idempotent_replay) "status=$($aReplay.Status);video=$($aReplay.Json.video_id)"
Check 'project.contains.three.videos' ((@($videoA,$videoB,$videoC)|Select-Object -Unique).Count-eq3) "$videoA,$videoB,$videoC"
$videos=Request GET "videos.php?project_id=$projectId" $owner.Session; $revision=[int]$videos.Json.project_revision
Check 'f12.defaults.preserved' ((@($videos.Json.videos|Where-Object{[int]$_.requested_clip_count-ne3-or$_.clip_count_mode-ne'fixed'}).Count)-eq0) 'all new videos fixed:3'

$settingsB=Request GET "project-settings.php?project_id=$projectId&video_id=$videoB" $owner.Session
Check 'settings.initially.inherited' ($settingsB.Status-eq200-and@($settingsB.Json.settings.psobject.Properties.Value|Where-Object{$_.source-ne'inherited'}).Count-eq0) 'all sources inherited'
$default1=Request PATCH 'project-settings.php' $owner.Session @{action='defaults';project_id=$projectId;expected_revision=[int]$settingsB.Json.defaults.revision;settings=@{objective='Teach one idea';target_platform='YouTube Shorts';min_duration_ms=15000;max_duration_ms=45000;edit_intensity='balanced'}} $owner.Csrf
$override=Request PATCH 'project-settings.php' $owner.Session @{action='override';project_id=$projectId;video_id=$videoB;setting_key='objective';value='Drive clicks from B only'} $owner.Csrf
$settingsC=Request GET "project-settings.php?project_id=$projectId&video_id=$videoC" $owner.Session
Check 'override.affects.only.video.b' ($override.Status-eq200-and$override.Json.settings.objective.source-eq'overridden'-and$settingsC.Json.settings.objective.value-eq'Teach one idea'-and$settingsC.Json.settings.objective.source-eq'inherited') "b=$($override.Json.settings.objective.value);c=$($settingsC.Json.settings.objective.value)"
$defaultsNow=Request GET "project-settings.php?project_id=$projectId" $owner.Session
$default2=Request PATCH 'project-settings.php' $owner.Session @{action='defaults';project_id=$projectId;expected_revision=[int]$defaultsNow.Json.defaults.revision;settings=@{objective='Promote the full video'}} $owner.Csrf
$afterDefaultB=Request GET "project-settings.php?project_id=$projectId&video_id=$videoB" $owner.Session; $afterDefaultC=Request GET "project-settings.php?project_id=$projectId&video_id=$videoC" $owner.Session
Check 'default.change.preserves.override' ($afterDefaultB.Json.settings.objective.value-eq'Drive clicks from B only'-and$afterDefaultC.Json.settings.objective.value-eq'Promote the full video') "b=$($afterDefaultB.Json.settings.objective.value);c=$($afterDefaultC.Json.settings.objective.value)"
$reset=Request PATCH 'project-settings.php' $owner.Session @{action='reset';project_id=$projectId;video_id=$videoB;setting_key='objective'} $owner.Csrf
Check 'override.reset.current.default' ($reset.Status-eq200-and$reset.Json.settings.objective.source-eq'inherited'-and$reset.Json.settings.objective.value-eq'Promote the full video') "source=$($reset.Json.settings.objective.source);value=$($reset.Json.settings.objective.value)"
$overrideAgain=Request PATCH 'project-settings.php' $owner.Session @{action='override';project_id=$projectId;video_id=$videoB;setting_key='objective';value='Snapshot B objective'} $owner.Csrf

$singleGeneration=Request POST 'generations.php' $owner.Session @{project_id=$projectId;video_id=$videoB;request_id="snapshot-generation-$stamp"} $owner.Csrf; $generationId=[int]$singleGeneration.Json.generation_run_id
Check 'generation.uses.resolved.override' ($singleGeneration.Status-eq202-and$singleGeneration.Json.resolved_settings.objective-eq'Snapshot B objective'-and$singleGeneration.Json.resolved_settings.objective_source-eq'video') "run=$generationId;objective=$($singleGeneration.Json.resolved_settings.objective);source=$($singleGeneration.Json.resolved_settings.objective_source)"
$defaultsBeforeMutation=Request GET "project-settings.php?project_id=$projectId" $owner.Session
$mutate=Request PATCH 'project-settings.php' $owner.Session @{action='defaults';project_id=$projectId;expected_revision=[int]$defaultsBeforeMutation.Json.defaults.revision;settings=@{objective='Changed after snapshot'}} $owner.Csrf
$snapshotLine=& 'E:\Xamppp\mysql\bin\mysql.exe' -N -B -uroot clip_saas -e "SELECT CONCAT(objective,'|',objective_source,'|',project_defaults_revision) FROM generation_setting_snapshots WHERE generation_run_id=$generationId"
Check 'generation.snapshot.immutable' ($snapshotLine-like'Snapshot B objective|video|*') $snapshotLine

$rename=Request PATCH 'videos.php' $owner.Session @{action='rename';project_id=$projectId;video_id=$videoB;name='B renamed identity'} $owner.Csrf
$order=@($videoC,$videoB,$videoA); $reorder=Request PATCH 'videos.php' $owner.Session @{action='reorder';project_id=$projectId;ordered_video_ids=$order;expected_project_revision=$revision} $owner.Csrf
if($reorder.Status-eq409){$fresh=Request GET "videos.php?project_id=$projectId" $owner.Session;$reorder=Request PATCH 'videos.php' $owner.Session @{action='reorder';project_id=$projectId;ordered_video_ids=$order;expected_project_revision=[int]$fresh.Json.project_revision} $owner.Csrf}
Check 'rename.reorder.identity.stable' ($rename.Status-eq200-and$reorder.Status-eq200-and(@($reorder.Json.videos|ForEach-Object{[int]$_.video_id})-join',')-eq($order-join',')) "rename=$($rename.Status);reorder=$($reorder.Status)"

$archiveC=Request PATCH 'videos.php' $owner.Session @{action='archive';project_id=$projectId;video_id=$videoC} $owner.Csrf; Check 'archive.preserves.siblings' ($archiveC.Status-eq200-and@($archiveC.Json.videos).Count-eq2-and@($archiveC.Json.videos.video_id)-contains$videoA-and@($archiveC.Json.videos.video_id)-contains$videoB) "status=$($archiveC.Status);remaining=$(@($archiveC.Json.videos.video_id)-join',')"
$batchRowsBefore=[int](& 'E:\Xamppp\mysql\bin\mysql.exe' -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM batch_generation_requests WHERE project_id=$projectId")
$invalidBatch=Request POST 'batch-generations.php' $owner.Session @{project_id=$projectId;video_ids=@($videoA,$videoC);request_id="invalid-batch-$stamp"} $owner.Csrf
$batchRowsAfter=[int](& 'E:\Xamppp\mysql\bin\mysql.exe' -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM batch_generation_requests WHERE project_id=$projectId")
Check 'archived.batch.zero.side.effects' ($invalidBatch.Status-eq409-and$batchRowsAfter-eq$batchRowsBefore) "status=$($invalidBatch.Status);before=$batchRowsBefore;after=$batchRowsAfter"
$foreignBatch=Request POST 'batch-generations.php' $outsider.Session @{project_id=$projectId;video_ids=@($videoA);request_id="foreign-batch-$stamp"} $outsider.Csrf; Check 'batch.authorization.zero.side.effects' ($foreignBatch.Status-eq404) "status=$($foreignBatch.Status)"
$active=Request GET "videos.php?project_id=$projectId" $owner.Session; $batchRequestId="valid-batch-$stamp"; $batchBody=@{project_id=$projectId;video_ids=@($videoA,$videoB);expected_project_revision=[int]$active.Json.project_revision;request_id=$batchRequestId}
$batch=Request POST 'batch-generations.php' $owner.Session $batchBody $owner.Csrf; $batchReplay=Request POST 'batch-generations.php' $owner.Session $batchBody $owner.Csrf
$jobs=@($batch.Json.items|ForEach-Object{[int]$_.processing_job_id}); $batchVideos=@($batch.Json.items|ForEach-Object{[int]$_.video_id})
Check 'batch.separate.traceable.children' ($batch.Status-eq202-and$jobs.Count-eq2-and($jobs|Select-Object -Unique).Count-eq2-and($batchVideos-join',')-eq"$videoA,$videoB") "status=$($batch.Status);jobs=$($jobs-join',');videos=$($batchVideos-join',')"
Check 'batch.idempotent.replay' ($batchReplay.Status-eq200-and$batchReplay.Json.idempotent_replay-and(@($batchReplay.Json.items.processing_job_id)-join',')-eq($jobs-join',')) "status=$($batchReplay.Status);jobs=$(@($batchReplay.Json.items.processing_job_id)-join',')"
$archiveBusy=Request PATCH 'videos.php' $owner.Session @{action='archive';project_id=$projectId;video_id=$videoA} $owner.Csrf; Check 'active.batch.blocks.archive.race' ($archiveBusy.Status-eq409-and$archiveBusy.Json.error-eq'video_has_active_jobs') "status=$($archiveBusy.Status);error=$($archiveBusy.Json.error)"

$singleProject=Upload $owner $FixtureA 'Legacy single source' 0 "legacy-single-$stamp"; $singleCandidates=Request GET "candidates.php?project_id=$($singleProject.Json.project_id)" $owner.Session
Check 'single.video.compatibility' ($singleProject.Status-eq201-and$singleCandidates.Status-eq200-and[int]$singleCandidates.Json.video_id-eq[int]$singleProject.Json.video_id) "upload=$($singleProject.Status);candidates=$($singleCandidates.Status)"

$summary=[pscustomobject]@{run_id='20260824-f01-f02-f03-project-management';generated_at=(Get-Date).ToUniversalTime().ToString('o');project_id=$projectId;video_ids=@($videoA,$videoB,$videoC);generation_run_id=$generationId;batch_request_id=[int]$batch.Json.batch_generation_request_id;batch_job_ids=$jobs;passed=($checks|Where-Object pass).Count;failed=($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$summary|ConvertTo-Json -Depth 30|Set-Content -LiteralPath $EvidencePath -Encoding utf8; "RESULT passed=$($summary.passed) failed=$($summary.failed) evidence=$EvidencePath"; if($summary.failed){exit 1};exit 0
