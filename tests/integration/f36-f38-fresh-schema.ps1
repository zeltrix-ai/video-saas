param([string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f36-f38-specialist-plan-foundation\T2\fresh-schema.txt')
$ErrorActionPreference='Stop'
$mysql='E:\Xamppp\mysql\bin\mysql.exe'
$stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$db="clip_saas_f36_f38_$stamp"
if($db-notmatch'^clip_saas_f36_f38_[0-9]+$'){throw 'Unsafe temporary database name.'}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) "$db.sql"
try {
  $schema=(Get-Content -Raw -LiteralPath 'database/schema.sql').Replace('CREATE DATABASE IF NOT EXISTS clip_saas',"CREATE DATABASE IF NOT EXISTS $db").Replace('USE clip_saas;',"USE $db;")
  $seed=(Get-Content -Raw -LiteralPath 'database/seed.sql').Replace('USE clip_saas;',"USE $db;")
  [System.IO.File]::WriteAllText($temp,$schema+"`r`n"+$seed,[System.Text.UTF8Encoding]::new($false))
  & $mysql -uroot --execute="source $($temp.Replace('\','/'))" 2>&1|Tee-Object -Variable importOutput|Out-Null
  if($LASTEXITCODE-ne0){throw "Fresh schema import failed: $importOutput"}
  $counts=& $mysql -uroot -N -B $db -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$db' AND table_name IN ('edit_plans','edit_plan_actions','edit_plan_executions','edit_plan_events','specialist_pipeline_runs','specialist_stage_runs','specialist_stage_cache','pipeline_qa_handoffs'); SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='$db' AND trigger_name IN ('trg_edit_plan_actions_immutable','trg_edit_plan_executions_immutable','trg_edit_plan_events_immutable'); SELECT COUNT(*) FROM job_types WHERE type_key='specialist_pipeline'; SELECT COUNT(*) FROM job_stage_policies jsp JOIN job_types jt ON jt.job_type_id=jsp.job_type_id WHERE jt.type_key='specialist_pipeline' AND jsp.policy_version='job-policy.v1';"
  $values=@($counts|ForEach-Object{[int]$_})
  $pass=$values.Count-eq4-and$values[0]-eq8-and$values[1]-eq3-and$values[2]-eq1-and$values[3]-eq14
  $result="tables=$($values[0])`nimmutable_triggers=$($values[1])`njob_types=$($values[2])`nstage_policies=$($values[3])`nresult=$(if($pass){'PASS'}else{'FAIL'})"
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $EvidencePath)|Out-Null
  Set-Content -LiteralPath $EvidencePath -Value $result -Encoding utf8
  Write-Output $result
  if(-not$pass){exit 1}
} finally {
  if($db-match'^clip_saas_f36_f38_[0-9]+$'){& $mysql -uroot -e "DROP DATABASE IF EXISTS $db"|Out-Null}
  if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}
}
