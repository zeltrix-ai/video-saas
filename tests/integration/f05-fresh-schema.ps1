param([string]$EvidencePath='E:\Clip SAAS\qa\runs\20260824-f05-ai-campaign-rule-extraction\T2\fresh-schema.txt')
$ErrorActionPreference='Stop'; $mysql='E:\Xamppp\mysql\bin\mysql.exe'; $stamp=[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); $db="clip_saas_f05_$stamp"
if($db-notmatch'^clip_saas_f05_[0-9]+$'){throw 'Unsafe temporary database name.'}; $temp=Join-Path ([IO.Path]::GetTempPath()) "$db.sql"
try {
  $schema=(Get-Content -Raw database/schema.sql).Replace('CREATE DATABASE IF NOT EXISTS clip_saas',"CREATE DATABASE IF NOT EXISTS $db").Replace('USE clip_saas;',"USE $db;")
  $seed=(Get-Content -Raw database/seed.sql).Replace('USE clip_saas;',"USE $db;")
  [IO.File]::WriteAllText($temp,$schema+"`r`n"+$seed,[Text.UTF8Encoding]::new($false)); & $mysql -uroot --execute="source $($temp.Replace('\','/'))"
  if($LASTEXITCODE-ne0){throw 'Fresh schema import failed.'}
  $values=@(& $mysql -uroot -N -B $db -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$db' AND table_name IN ('guideline_text_anchors','campaign_rule_extraction_batches','campaign_rule_proposals','campaign_rule_extraction_stage_runs','campaign_rule_extraction_events'); SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='$db' AND trigger_name IN ('trg_guideline_text_anchors_immutable','trg_campaign_rule_proposals_immutable','trg_campaign_rule_events_immutable','trg_campaign_rule_batch_frozen_context'); SELECT COUNT(*) FROM job_types WHERE type_key='campaign_rule_extract'; SELECT COUNT(*) FROM job_stage_policies jsp JOIN job_types jt ON jt.job_type_id=jsp.job_type_id WHERE jt.type_key='campaign_rule_extract';"|ForEach-Object{[int]$_})
  $pass=$values.Count-eq4-and$values[0]-eq5-and$values[1]-eq4-and$values[2]-eq1-and$values[3]-eq9
  $result="tables=$($values[0])`nimmutable_or_frozen_triggers=$($values[1])`njob_types=$($values[2])`nstage_policies=$($values[3])`nresult=$(if($pass){'PASS'}else{'FAIL'})"
  New-Item -ItemType Directory -Force (Split-Path -Parent $EvidencePath)|Out-Null; Set-Content $EvidencePath $result -Encoding utf8; $result; if(-not$pass){exit 1}
} finally { if($db-match'^clip_saas_f05_[0-9]+$'){& $mysql -uroot -e "DROP DATABASE IF EXISTS $db"|Out-Null}; Remove-Item $temp -Force -ErrorAction SilentlyContinue }
