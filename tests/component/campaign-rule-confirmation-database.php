<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';
$pdo=Database::connection();$passed=0;$failed=0;
$admin=new PDO('mysql:host=127.0.0.1;port=3306;dbname=clip_saas;charset=utf8mb4','root','',[PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION,PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC]);
$check=function(bool $ok,string $name)use(&$passed,&$failed){if($ok){$passed++;echo "PASS $name\n";}else{$failed++;echo "FAIL $name\n";}};
$scalar=function(string $sql)use($pdo){return(int)$pdo->query($sql)->fetchColumn();};
$database=(string)$pdo->query('SELECT DATABASE()')->fetchColumn();
$tables=['campaign_rule_review_drafts','campaign_rule_versions','campaign_rule_version_items','campaign_rule_active_versions','campaign_rule_confirmation_events'];
$quoted="'".implode("','",$tables)."'";
$check($scalar("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name IN ($quoted)")===5,'all F06 tables exist');
$check($scalar("SELECT COUNT(*) FROM information_schema.columns WHERE table_schema=DATABASE() AND column_name='campaign_rule_version_id' AND table_name IN ('processing_jobs','generation_runs','generation_setting_snapshots')")===3,'generation and job snapshots store exact confirmed version');
$triggerNames=array_column($admin->query('SHOW TRIGGERS')->fetchAll(PDO::FETCH_ASSOC),'Trigger');
$check(count(array_intersect(['trg_campaign_rule_versions_immutable','trg_campaign_rule_version_items_immutable','trg_campaign_rule_confirmation_events_immutable','trg_campaign_rule_versions_no_delete','trg_campaign_rule_version_items_no_delete','trg_campaign_rule_confirmation_events_no_delete'],$triggerNames))===6,'confirmed history rejects update and delete');
$check($scalar("SELECT COUNT(*) FROM information_schema.referential_constraints WHERE constraint_schema=DATABASE() AND constraint_name IN ('fk_confirmed_rule_source_proposal','fk_active_rule_version_context','fk_generation_campaign_rule_version','fk_job_campaign_rule_version')")===4,'context lineage foreign keys exist');
$check($scalar("SELECT COUNT(*) FROM campaign_rule_versions v JOIN campaign_rule_active_versions a ON a.campaign_rule_version_id=v.campaign_rule_version_id WHERE a.workspace_id<>v.workspace_id OR a.project_id<>v.project_id OR a.campaign_guideline_id<>v.campaign_guideline_id")===0,'active pointers have no context leaks');
$check($scalar("SELECT COUNT(*) FROM campaign_rule_version_items i JOIN campaign_rule_versions v ON v.campaign_rule_version_id=i.campaign_rule_version_id JOIN campaign_rule_proposals p ON p.campaign_rule_proposal_id=i.campaign_rule_proposal_id WHERE i.campaign_rule_extraction_batch_id<>v.campaign_rule_extraction_batch_id OR p.campaign_rule_extraction_batch_id<>i.campaign_rule_extraction_batch_id")===0,'confirmed item lineage has no proposal leaks');
echo "RESULT passed=$passed failed=$failed\n";exit($failed?1:0);
