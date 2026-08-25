param(
  [string]$BaseUrl='http://127.0.0.1/takeclipps/api',
  [string]$FixtureA='E:\Clip SAAS\qa\runs\20260823-structure-phase3\artifacts\scene-silence.mp4',
  [string]$FixtureB='E:\Clip SAAS\qa\runs\2026-08-23-full-site-test\fixtures\upload-test.mp4',
  [string]$FixtureC='E:\Clip SAAS\qa\runs\20260823-confirmed-problem-fixes\artifacts\shopify-first-15s.mp4',
  [string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f01-f02-f03-project-management\local-concurrency-results.json'
)
$ErrorActionPreference='Stop'; $checks=[System.Collections.Generic.List[object]]::new(); $stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
function Check([string]$Name,[bool]$Pass,[object]$Detail){$checks.Add([pscustomobject]@{name=$Name;pass=$Pass;detail=[string]$Detail})|Out-Null;if($Pass){"PASS $Name"}else{Write-Warning "FAIL $Name :: $Detail"}}
function InvokeJson([string]$Method,[string]$Path,[object]$Session,[object]$Body,[string]$Csrf,[hashtable]$Form){$h=@{Accept='application/json'};if($Csrf){$h['X-CSRF-Token']=$Csrf};$a=@{Uri="$BaseUrl/$Path";Method=$Method;Headers=$h;WebSession=$Session;SkipHttpErrorCheck=$true};if($null-ne$Body){$a.ContentType='application/json';$a.Body=$Body|ConvertTo-Json -Depth 12 -Compress};if($Form){$a.Form=$Form};$r=Invoke-WebRequest @a;$j=$null;try{$j=$r.Content|ConvertFrom-Json -Depth 20}catch{};[pscustomobject]@{Status=[int]$r.StatusCode;Json=$j}}
$session=[Microsoft.PowerShell.Commands.WebRequestSession]::new();$auth=InvokeJson POST 'auth/register.php' $session @{email="concurrency-$stamp@takeclipps.test";display_name='Concurrency QA';password="Concurrency-$stamp-Only!"} '' $null;$csrf=[string]$auth.Json.csrf_token;$workspace=[int]$auth.Json.workspace_id
$cookie=($session.Cookies.GetCookies([uri]$BaseUrl)|ForEach-Object{"$($_.Name)=$($_.Value)"})-join'; '
$fixtureCopyDir=Join-Path (Split-Path -Parent $EvidencePath) 'concurrency-fixtures'
New-Item -ItemType Directory -Force -Path $fixtureCopyDir|Out-Null
$fixtureCopyA=Join-Path $fixtureCopyDir 'scene-silence-a.mp4'
$fixtureCopyB=Join-Path $fixtureCopyDir 'scene-silence-b.mp4'
Copy-Item -LiteralPath $FixtureA -Destination $fixtureCopyA -Force
Copy-Item -LiteralPath $FixtureA -Destination $fixtureCopyB -Force
$parallelFixtures=@($fixtureCopyA,$fixtureCopyB)

$createRequest="concurrent-create-$stamp";$createJson=@{workspace_id=$workspace;request_id=$createRequest;name='Concurrent project';objective='Grow reach';target_platform='All platforms'}|ConvertTo-Json -Compress
$createResults=1..2|ForEach-Object -Parallel {$r=Invoke-WebRequest -Uri "$using:BaseUrl/projects.php" -Method POST -Headers @{Accept='application/json';Cookie=$using:cookie;'X-CSRF-Token'=$using:csrf} -ContentType 'application/json' -Body $using:createJson -SkipHttpErrorCheck;[pscustomobject]@{Status=[int]$r.StatusCode;Body=$r.Content}} -ThrottleLimit 2
$createIds=@($createResults|ForEach-Object{[int](($_.Body|ConvertFrom-Json).project_id)});$projectId=$createIds[0]
$projectCount=[int](& 'E:\Xamppp\mysql\bin\mysql.exe' -N -B -uroot clip_saas -e "SELECT COUNT(*) FROM projects WHERE created_by_user_id=$($auth.Json.user_id) AND create_request_id='$createRequest'")
Check 'concurrent.empty.create.one.project' ($projectCount-eq1-and($createIds|Select-Object -Unique).Count-eq1-and@($createResults.Status|Where-Object{$_-in@(200,201)}).Count-eq2) "statuses=$(@($createResults.Status)-join',');ids=$($createIds-join',');rows=$projectCount"

$uploadRequest="concurrent-upload-$stamp"
$uploadResults=$parallelFixtures|ForEach-Object -Parallel {$form=@{video=Get-Item -LiteralPath $_;workspace_id=[string]$using:workspace;project_id=[string]$using:projectId;request_id=$using:uploadRequest;video_name='Concurrent source'};$r=Invoke-WebRequest -Uri "$using:BaseUrl/uploads.php" -Method POST -Headers @{Accept='application/json';Cookie=$using:cookie;'X-CSRF-Token'=$using:csrf} -Form $form -SkipHttpErrorCheck;[pscustomobject]@{Status=[int]$r.StatusCode;Body=$r.Content}} -ThrottleLimit 2
$uploadReplay=InvokeJson POST 'uploads.php' $session $null $csrf @{video=Get-Item $FixtureA;workspace_id=[string]$workspace;project_id=[string]$projectId;request_id=$uploadRequest;video_name='Concurrent source'}
$uploadRow=& 'E:\Xamppp\mysql\bin\mysql.exe' -N -B -uroot clip_saas -e "SELECT CONCAT(COUNT(*),'|',COUNT(DISTINCT video_id),'|',COUNT(DISTINCT media_asset_id),'|',MAX(status)) FROM upload_requests WHERE requested_by_user_id=$($auth.Json.user_id) AND request_id='$uploadRequest'"
$videoA=[int]$uploadReplay.Json.video_id
Check 'concurrent.upload.one.asset.video' ($uploadReplay.Status-eq200-and$uploadReplay.Json.idempotent_replay-and$uploadRow-eq'1|1|1|completed') "statuses=$(@($uploadResults.Status)-join',');replay=$($uploadReplay.Status);row=$uploadRow"

function AddVideo([string]$Path,[string]$Name,[string]$Request){InvokeJson POST 'uploads.php' $session $null $csrf @{video=Get-Item $Path;workspace_id=[string]$workspace;project_id=[string]$projectId;request_id=$Request;video_name=$Name}}
$b=AddVideo $FixtureB 'Race sibling B' "race-b-$stamp";$c=AddVideo $FixtureC 'Race sibling C' "race-c-$stamp";$videoB=[int]$b.Json.video_id;$videoC=[int]$c.Json.video_id
$videos=InvokeJson GET "videos.php?project_id=$projectId" $session $null '' $null;$revision=[int]$videos.Json.project_revision
$order1=@{action='reorder';project_id=$projectId;ordered_video_ids=@($videoC,$videoB,$videoA);expected_project_revision=$revision}|ConvertTo-Json -Compress
$order2=@{action='reorder';project_id=$projectId;ordered_video_ids=@($videoB,$videoA,$videoC);expected_project_revision=$revision}|ConvertTo-Json -Compress
$orderBodies=@($order1,$order2)
$orderResults=$orderBodies|ForEach-Object -Parallel {$r=Invoke-WebRequest -Uri "$using:BaseUrl/videos.php" -Method PATCH -Headers @{Accept='application/json';Cookie=$using:cookie;'X-CSRF-Token'=$using:csrf} -ContentType 'application/json' -Body $_ -SkipHttpErrorCheck;[pscustomobject]@{Status=[int]$r.StatusCode;Body=$r.Content}} -ThrottleLimit 2
$afterOrder=InvokeJson GET "videos.php?project_id=$projectId" $session $null '' $null;$finalIds=@($afterOrder.Json.videos|ForEach-Object{[int]$_.video_id})
Check 'concurrent.reorder.optimistic.lock' (@($orderResults.Status|Where-Object{$_-eq200}).Count-eq1-and@($orderResults.Status|Where-Object{$_-eq409}).Count-eq1-and($finalIds|Select-Object -Unique).Count-eq3) "statuses=$(@($orderResults.Status)-join',');ids=$($finalIds-join',')"

$defaults=InvokeJson GET "project-settings.php?project_id=$projectId" $session $null '' $null;$settingsRevision=[int]$defaults.Json.defaults.revision
$settingsBodies=@(
  (@{action='defaults';project_id=$projectId;expected_revision=$settingsRevision;settings=@{objective='Concurrent A'}}|ConvertTo-Json -Depth 5 -Compress),
  (@{action='defaults';project_id=$projectId;expected_revision=$settingsRevision;settings=@{objective='Concurrent B'}}|ConvertTo-Json -Depth 5 -Compress)
)
$settingsResults=$settingsBodies|ForEach-Object -Parallel {$r=Invoke-WebRequest -Uri "$using:BaseUrl/project-settings.php" -Method PATCH -Headers @{Accept='application/json';Cookie=$using:cookie;'X-CSRF-Token'=$using:csrf} -ContentType 'application/json' -Body $_ -SkipHttpErrorCheck;[pscustomobject]@{Status=[int]$r.StatusCode}} -ThrottleLimit 2
$afterSettings=InvokeJson GET "project-settings.php?project_id=$projectId" $session $null '' $null
Check 'concurrent.defaults.one_revision_wins' (@($settingsResults.Status|Where-Object{$_-eq200}).Count-eq1-and@($settingsResults.Status|Where-Object{$_-eq409}).Count-eq1-and[int]$afterSettings.Json.defaults.revision-eq($settingsRevision+1)) "statuses=$(@($settingsResults.Status)-join',');revision=$($afterSettings.Json.defaults.revision)"

$fresh=InvokeJson GET "videos.php?project_id=$projectId" $session $null '' $null;$raceRevision=[int]$fresh.Json.project_revision
$batchJson=@{project_id=$projectId;video_ids=@($videoA);expected_project_revision=$raceRevision;request_id="batch-archive-race-$stamp"}|ConvertTo-Json -Compress
$archiveJson=@{action='archive';project_id=$projectId;video_id=$videoA}|ConvertTo-Json -Compress
$raceOps=@([pscustomobject]@{Path='batch-generations.php';Body=$batchJson},[pscustomobject]@{Path='videos.php';Body=$archiveJson})
$raceResults=$raceOps|ForEach-Object -Parallel {$r=Invoke-WebRequest -Uri "$using:BaseUrl/$($_.Path)" -Method $(if($_.Path-like'batch*'){'POST'}else{'PATCH'}) -Headers @{Accept='application/json';Cookie=$using:cookie;'X-CSRF-Token'=$using:csrf} -ContentType 'application/json' -Body $_.Body -SkipHttpErrorCheck;[pscustomobject]@{Path=$_.Path;Status=[int]$r.StatusCode;Body=$r.Content}} -ThrottleLimit 2
$afterRace=InvokeJson GET "videos.php?project_id=$projectId" $session $null '' $null;$siblingIds=@($afterRace.Json.videos|ForEach-Object{[int]$_.video_id});$raceSuccess=@($raceResults.Status|Where-Object{$_-in@(200,202)}).Count;$raceConflict=@($raceResults.Status|Where-Object{$_-eq409}).Count
Check 'batch.archive.race.exactly_one_wins' ($raceSuccess-eq1-and$raceConflict-eq1-and$siblingIds-contains$videoB-and$siblingIds-contains$videoC) "statuses=$(@($raceResults.Status)-join',');siblings=$($siblingIds-join',')"

$summary=[pscustomobject]@{run_id='20260824-f01-f02-f03-project-management-local-concurrency';generated_at=(Get-Date).ToUniversalTime().ToString('o');project_id=$projectId;video_ids=@($videoA,$videoB,$videoC);passed=($checks|Where-Object pass).Count;failed=($checks|Where-Object{-not$_.pass}).Count;checks=$checks}
$summary|ConvertTo-Json -Depth 15|Set-Content -LiteralPath $EvidencePath -Encoding utf8;"RESULT passed=$($summary.passed) failed=$($summary.failed)";if($summary.failed){exit 1};exit 0
