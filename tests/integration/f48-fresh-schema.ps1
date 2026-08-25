param([string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f48-monitoring-versioning-rollback\T2\fresh-schema.txt')
$ErrorActionPreference='Stop';$mysql='E:\Xamppp\mysql\bin\mysql.exe';$stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds();$db="clip_saas_f48_$stamp"
if($db-notmatch'^clip_saas_f48_[0-9]+$'){throw 'Unsafe temporary database name.'}
$temp=Join-Path ([System.IO.Path]::GetTempPath()) "$db.sql"
try{
  $schema=(Get-Content -Raw -LiteralPath 'database/schema.sql').Replace('CREATE DATABASE IF NOT EXISTS clip_saas',"CREATE DATABASE IF NOT EXISTS $db").Replace('USE clip_saas;',"USE $db;")
  $seed=(Get-Content -Raw -LiteralPath 'database/seed.sql').Replace('USE clip_saas;',"USE $db;")
  [System.IO.File]::WriteAllText($temp,$schema+"`r`n"+$seed,[System.Text.UTF8Encoding]::new($false))
  & $mysql -uroot --execute="source $($temp.Replace('\','/'))" 2>&1|Tee-Object -Variable importOutput|Out-Null
  if($LASTEXITCODE-ne0){throw "Fresh schema import failed: $importOutput"}
  $counts=& $mysql -uroot -N -B $db -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$db' AND table_name IN ('release_components','release_component_versions','release_bundles','release_bundle_components','workspace_release_pointers','release_snapshots','release_audit_events','telemetry_events','monitoring_alert_rules','monitoring_alerts'); SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='$db' AND column_name='release_snapshot_id' AND table_name IN ('processing_jobs','generation_runs','edit_versions','render_jobs'); SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='$db' AND trigger_name IN ('trg_release_component_versions_immutable','trg_release_bundles_immutable','trg_release_snapshots_immutable','trg_release_audit_events_immutable');"
  $values=@($counts|ForEach-Object{[int]$_});$pass=$values.Count-eq3-and$values[0]-eq10-and$values[1]-eq4-and$values[2]-eq4
  $result="tables=$($values[0])`nlineage_columns=$($values[1])`nimmutable_triggers=$($values[2])`nresult=$(if($pass){'PASS'}else{'FAIL'})"
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $EvidencePath)|Out-Null;Set-Content -LiteralPath $EvidencePath -Value $result -Encoding utf8;Write-Output $result
  if(-not$pass){exit 1}
}finally{
  if($db-match'^clip_saas_f48_[0-9]+$'){& $mysql -uroot -e "DROP DATABASE IF EXISTS $db"|Out-Null}
  if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}
}
