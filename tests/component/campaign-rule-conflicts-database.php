<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';
$pdo=Database::connection();$passed=0;$failed=0;
$check=function(bool $condition,string $name,mixed $detail=null)use(&$passed,&$failed):void{if($condition){$passed++;echo "PASS $name\n";}else{$failed++;echo "FAIL $name :: ".json_encode($detail)."\n";}};
$required=['campaign_rule_conflict_scans','campaign_rule_conflicts','campaign_rule_resolutions','campaign_rule_resolution_items','campaign_rule_compliance_results'];
$query=$pdo->query("SELECT table_name FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name LIKE 'campaign_rule_%'");$tables=$query->fetchAll(PDO::FETCH_COLUMN);
$check(!array_diff($required,$tables),'F07 persistence tables exist',$tables);
$columns=$pdo->query("SELECT column_name FROM information_schema.columns WHERE table_schema=DATABASE() AND table_name='campaign_rule_version_items'")->fetchAll(PDO::FETCH_COLUMN);
$check(!array_diff(['scope_level','scope_target','governed_subject','constraint_kind','constraint_payload'],$columns),'confirmed rule scope and constraint columns exist',$columns);
$version=$pdo->query('SELECT campaign_rule_version_id,project_id,confirmed_by_user_id FROM campaign_rule_versions ORDER BY campaign_rule_version_id DESC LIMIT 1')->fetch();
if($version){
    $first=CampaignRuleConflictService::scan($pdo,(int)$version['project_id'],(int)$version['campaign_rule_version_id'],(int)$version['confirmed_by_user_id'],[]);
    $second=CampaignRuleConflictService::scan($pdo,(int)$version['project_id'],(int)$version['campaign_rule_version_id'],(int)$version['confirmed_by_user_id'],[]);
    $check((int)$first['campaign_rule_conflict_scan_id']===(int)$second['campaign_rule_conflict_scan_id']&&(bool)$second['idempotent_replay'],'scan persistence is idempotent',[$first,$second]);
    $listing=CampaignRuleConflictService::listing($pdo,(int)$version['project_id'],(int)$version['confirmed_by_user_id']);
    $check((int)$listing['project_id']===(int)$version['project_id']&&$listing['policy_version']===CampaignRuleConflictService::POLICY_VERSION,'authorized listing preserves exact context',$listing);
    try{$pdo->exec('UPDATE campaign_rule_conflict_scans SET blocking_count=99 WHERE campaign_rule_conflict_scan_id='.(int)$first['campaign_rule_conflict_scan_id']);$immutable=false;}catch(PDOException){$immutable=true;}
    $check($immutable,'persisted scans are immutable');
}else{$check(false,'existing confirmed F06 version available for component scan');$check(false,'scan persistence is idempotent');$check(false,'authorized listing preserves exact context');$check(false,'persisted scans are immutable');}
$immutableTables=['campaign_rule_conflicts'=>'campaign_rule_conflict_id','campaign_rule_resolutions'=>'campaign_rule_resolution_id','campaign_rule_resolution_items'=>'campaign_rule_resolution_item_id','campaign_rule_compliance_results'=>'campaign_rule_compliance_result_id'];$immutableCount=0;
foreach($immutableTables as $table=>$idColumn){$id=$pdo->query("SELECT $idColumn FROM $table ORDER BY $idColumn DESC LIMIT 1")->fetchColumn();if(!$id)continue;try{$pdo->exec("UPDATE $table SET $idColumn=$idColumn WHERE $idColumn=".(int)$id);}catch(PDOException){$immutableCount++;}}
$check($immutableCount===count($immutableTables),'all populated F07 history records reject mutation',[$immutableCount,count($immutableTables)]);
echo "RESULT passed=$passed failed=$failed\n";exit($failed?1:0);
