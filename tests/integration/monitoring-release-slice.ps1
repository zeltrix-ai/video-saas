param(
  [string]$BaseUrl='http://127.0.0.1/takeclipps/api',
  [string]$FixtureVideo='E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
  [string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f48-monitoring-versioning-rollback\T3\results.json'
)
$ErrorActionPreference='Stop'; $checks=[System.Collections.Generic.List[object]]::new(); $stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$password="Monitor-$stamp-Only!"; $php='E:\Xamppp\php\php.exe'; $python='E:\Clip SAAS\worker\.venv\Scripts\python.exe'; $worker='E:\Clip SAAS\worker\takeclipps_worker.py'; $mysql='E:\Xamppp\mysql\bin\mysql.exe'
function Request { param([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form)
  $headers=@{Accept='application/json'};if($Csrf){$headers['X-CSRF-Token']=$Csrf};$args=@{Uri="$BaseUrl/$Path";Method=$Method;Headers=$headers;SkipHttpErrorCheck=$true};if($Session){$args.WebSession=$Session};if($null-ne$Body){$args.ContentType='application/json';$args.Body=($Body|ConvertTo-Json -Depth 40 -Compress)};if($Form){$args.Form=$Form};$response=Invoke-WebRequest @args;$json=$null;try{$json=$response.Content|ConvertFrom-Json -Depth 60}catch{};[pscustomobject]@{Status=[int]$response.StatusCode;Json=$json;Raw=[string]$response.Content}
}
function Check([string]$Name,[bool]$Pass,[object]$Detail){$checks.Add([pscustomobject]@{name=$Name;pass=$Pass;detail=[string]$Detail})|Out-Null;if($Pass){"PASS $Name"}else{Write-Warning "FAIL $Name :: $Detail"}}
function New-User([string]$Label){$session=[Microsoft.PowerShell.Commands.WebRequestSession]::new();$r=Request POST 'auth/register.php' $session @{email="monitor-$Label-$stamp@takeclipps.test";display_name="Monitor $Label";password=$password} '';Check "auth.$Label" ($r.Status-eq201) $r.Raw;[pscustomobject]@{Session=$session;UserId=[int]$r.Json.user_id;WorkspaceId=[int]$r.Json.workspace_id;Csrf=[string]$r.Json.csrf_token}}
function Upload([object]$User){Request POST 'uploads.php' $User.Session $null $User.Csrf @{video=Get-Item -LiteralPath $FixtureVideo;workspace_id=[string]$User.WorkspaceId;project_name='F48 release lineage';video_name='F48 source';objective='Rollback QA';target_platform='YouTube Shorts'}}
function Generate([object]$User,[int]$Project,[int]$Video,[string]$Id){Request POST 'generations.php' $User.Session @{project_id=$Project;video_id=$Video;request_id=$Id;target_platform='YouTube Shorts';objective='Rollback QA';min_duration_ms=1000;max_duration_ms=5000;candidate_count=1;clip_count_mode='fixed';mode='simple'} $User.Csrf}
function ReleaseAction([object]$User,[string]$Action,[int]$Lock,[string]$Id,[int]$Bundle=0){$body=@{workspace_id=$User.WorkspaceId;action=$Action;expected_lock_version=$Lock;request_id=$Id;reason="F48 $Action integration fixture"};if($Bundle){$body.release_bundle_id=$Bundle};Request POST 'monitoring.php' $User.Session $body $User.Csrf}

$owner=New-User owner; $outsider=New-User outsider
$initial=Request GET "monitoring.php?workspace_id=$($owner.WorkspaceId)" $owner.Session
$baselineBundle=[int]$initial.Json.pointer.current_release_bundle_id; $baselineLock=[int]$initial.Json.pointer.lock_version
Check 'authorized.dashboard.bootstraps.version.complete.pointer' ($initial.Status-eq200-and$initial.Json.pointer.state-eq'active'-and@($initial.Json.pointer.manifest.psobject.Properties).Count-eq10-and$initial.Json.reproducibility.constraint-like'*bitwise*') $initial.Raw
$hidden=Request GET "monitoring.php?workspace_id=$($owner.WorkspaceId)" $outsider.Session
Check 'outside.workspace.telemetry.hidden' ($hidden.Status-eq403) $hidden.Raw
$viewerRole=[int](& $mysql -N -B -uroot clip_saas -e "SELECT role_id FROM roles WHERE role_key='viewer'"); & $mysql -uroot clip_saas -e "INSERT INTO workspace_members(workspace_id,user_id,role_id) VALUES($($owner.WorkspaceId),$($outsider.UserId),$viewerRole)"|Out-Null
$viewerRead=Request GET "monitoring.php?workspace_id=$($owner.WorkspaceId)" $outsider.Session; $viewerPause=Request POST 'monitoring.php' $outsider.Session @{workspace_id=$owner.WorkspaceId;action='pause';expected_lock_version=$baselineLock;request_id="f48-viewer-$stamp";reason='Viewer must not pause owner release'} $outsider.Csrf
Check 'viewer.cannot.view.or.control.release' ($viewerRead.Status-eq403-and$viewerPause.Status-eq403) "read=$($viewerRead.Status);pause=$($viewerPause.Status)"

$upload=Upload $owner; $project=[int]$upload.Json.project_id; $video=[int]$upload.Json.video_id
$before=Generate $owner $project $video "f48-before-$stamp"; $beforeSnapshot=[int]$before.Json.release_snapshot_id
Check 'new.generation.freezes.release.snapshot' ($upload.Status-eq201-and$before.Status-eq202-and$beforeSnapshot-gt0-and[int]$before.Json.release_snapshot_id-eq[int]$before.Json.release_snapshot_id) $before.Raw

$candidateRaw=& $php 'tests/helpers/create_release_candidate.php' $owner.WorkspaceId $owner.UserId "challenger-$stamp" 2>&1|Out-String; $candidate=$candidateRaw|ConvertFrom-Json; $challenger=[int]$candidate.release_bundle_id
$promote=ReleaseAction $owner 'promote' $baselineLock "f48-promote-$stamp" $challenger; $promoteReplay=ReleaseAction $owner 'promote' $baselineLock "f48-promote-$stamp" $challenger
Check 'promotion.authorized.idempotent.and.rollback.targeted' ($promote.Status-eq200-and[int]$promote.Json.current_release_bundle_id-eq$challenger-and$promoteReplay.Status-eq200-and$promoteReplay.Json.idempotent_replay) $promoteReplay.Raw
$during=Generate $owner $project $video "f48-during-$stamp"; $duringSnapshot=[int]$during.Json.release_snapshot_id
$workerRaw=& $python $worker --once --skip-qwen --job-id ([int]$during.Json.processing_job_id) 2>&1|Out-String; $workerExit=$LASTEXITCODE
$lineageDuring=& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(gr.release_snapshot_id,'|',pj.release_snapshot_id,'|',ev.release_snapshot_id,'|',rj.release_snapshot_id,'|',rs.release_bundle_id) FROM generation_runs gr JOIN processing_jobs pj ON pj.processing_job_id=gr.processing_job_id JOIN release_snapshots rs ON rs.release_snapshot_id=gr.release_snapshot_id LEFT JOIN clip_candidates c ON c.generation_run_id=gr.generation_run_id LEFT JOIN edits e ON e.clip_candidate_id=c.clip_candidate_id LEFT JOIN edit_versions ev ON ev.edit_version_id=e.current_edit_version_id LEFT JOIN render_jobs rj ON rj.edit_version_id=ev.edit_version_id WHERE gr.generation_run_id=$([int]$during.Json.generation_run_id) LIMIT 1"
$lineageDuring=([string]$lineageDuring).Trim()
Check 'generation.job.edit.render.share.exact.challenger.lineage' ($during.Status-eq202-and$workerExit-eq0-and$lineageDuring-eq"$duringSnapshot|$duringSnapshot|$duringSnapshot|$duringSnapshot|$challenger") $lineageDuring

$pause=ReleaseAction $owner 'pause' ([int]$promote.Json.lock_version) "f48-pause-$stamp"; $jobsBefore=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM processing_jobs WHERE project_id=$project")
$blocked=Generate $owner $project $video "f48-blocked-$stamp"; $jobsAfter=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM processing_jobs WHERE project_id=$project")
Check 'pause.blocks.new.work.with.zero.job.side.effects' ($pause.Status-eq200-and$pause.Json.state-eq'paused'-and$blocked.Status-eq409-and$blocked.Json.error-eq'release_paused'-and$jobsBefore-eq$jobsAfter) $blocked.Raw
$recover=ReleaseAction $owner 'recover' ([int]$pause.Json.lock_version) "f48-recover-$stamp"
$rollback=ReleaseAction $owner 'rollback' ([int]$recover.Json.lock_version) "f48-rollback-$stamp"; $rollbackReplay=ReleaseAction $owner 'rollback' ([int]$recover.Json.lock_version) "f48-rollback-$stamp"
$after=Generate $owner $project $video "f48-after-$stamp"; $afterBundle=[int](& $mysql -N -B -uroot clip_saas -e "SELECT release_bundle_id FROM release_snapshots WHERE release_snapshot_id=$([int]$after.Json.release_snapshot_id)")
Check 'rollback.restores.baseline.for.only.new.work' ($recover.Status-eq200-and$rollback.Status-eq200-and[int]$rollback.Json.current_release_bundle_id-eq$baselineBundle-and$rollbackReplay.Json.idempotent_replay-and$after.Status-eq202-and$afterBundle-eq$baselineBundle) $rollback.Raw
$historical=& $mysql -N -B -uroot clip_saas -e "SELECT CONCAT(rs.release_bundle_id,'|',COUNT(DISTINCT ev.edit_version_id),'|',COUNT(DISTINCT rj.render_job_id)) FROM release_snapshots rs LEFT JOIN edit_versions ev ON ev.release_snapshot_id=rs.release_snapshot_id LEFT JOIN render_jobs rj ON rj.release_snapshot_id=rs.release_snapshot_id WHERE rs.release_snapshot_id=$duringSnapshot GROUP BY rs.release_bundle_id"
Check 'historical.artifacts.retain.challenger.after.rollback' ($historical-eq"$challenger|1|1") $historical
$telemetry=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM telemetry_events WHERE release_snapshot_id=$duringSnapshot AND safe_dimensions NOT LIKE '%transcript%' AND safe_dimensions NOT LIKE '%source_path%'")
$audit=[int](& $mysql -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM release_audit_events WHERE workspace_id=$($owner.WorkspaceId) AND action_key IN ('bootstrap','promote','pause','recover','rollback')")
Check 'structured.telemetry.and.audit.are.safe.and.complete' ($telemetry-ge2-and$audit-eq5) "telemetry=$telemetry;audit=$audit"
$dashboard=Request GET "monitoring.php?workspace_id=$($owner.WorkspaceId)" $owner.Session
Check 'dashboard.shows.restored.pointer.and.immutable.audit' ($dashboard.Status-eq200-and[int]$dashboard.Json.pointer.current_release_bundle_id-eq$baselineBundle-and$dashboard.Json.audit.Count-ge5) $dashboard.Raw

$summary=[pscustomobject]@{run_id='20260824-f48-monitoring-versioning-rollback';generated_at=(Get-Date).ToUniversalTime().ToString('o');workspace_id=$owner.WorkspaceId;project_id=$project;video_id=$video;baseline_bundle_id=$baselineBundle;challenger_bundle_id=$challenger;before_snapshot_id=$beforeSnapshot;challenger_snapshot_id=$duringSnapshot;passed=($checks|Where-Object pass).Count;failed=($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $EvidencePath)|Out-Null;$summary|ConvertTo-Json -Depth 50|Set-Content -LiteralPath $EvidencePath -Encoding utf8
"RESULT passed=$($summary.passed) failed=$($summary.failed) evidence=$EvidencePath";if($summary.failed){exit 1};exit 0
