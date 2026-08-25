<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/web/src/bootstrap.php';

$pdo=Database::connection(); $checks=[];
$check=static function(bool $pass,string $name,string $detail='')use(&$checks):void{$checks[]=[$pass,$name];fwrite($pass?STDOUT:STDERR,($pass?'PASS ':'FAIL ').$name.($detail!==''?" · {$detail}":'').PHP_EOL);};
$scalar=static fn(string $sql):int=>(int)$pdo->query($sql)->fetchColumn();

$requiredColumns=['current_edit_version_id','source_kind','request_source','state_snapshot','affected_properties','preserved_properties','locks_snapshot','component_versions','version_checksum','restored_from_edit_version_id'];
$columnCount=$scalar("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND COLUMN_NAME IN ('".implode("','",$requiredColumns)."') AND TABLE_NAME IN ('edits','edit_versions')");
$check($columnCount===count($requiredColumns),'all edit history columns are migrated',"columns={$columnCount}");
$check($scalar("SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('edit_drafts','edit_version_qa_references')")===2,'draft and QA-reference stores exist');
$immutable=false;
try {
    $pdo->beginTransaction();
    $pdo->exec("UPDATE edit_versions SET change_summary='component rewrite must fail' ORDER BY edit_version_id LIMIT 1");
} catch (PDOException $exception) {
    $immutable=str_contains(strtolower($exception->getMessage()),'immutable');
} finally {
    if($pdo->inTransaction())$pdo->rollBack();
}
$check($immutable,'database behavior rejects committed-version rewrites');
$check($scalar('SELECT COUNT(*) FROM edit_versions WHERE state_snapshot IS NULL OR NOT JSON_VALID(state_snapshot) OR LENGTH(version_checksum)<>64')===0,'all versions have valid state and checksum');
$check($scalar('SELECT COUNT(*) FROM edits e LEFT JOIN edit_versions ev ON ev.edit_version_id=e.current_edit_version_id AND ev.edit_id=e.edit_id WHERE e.current_edit_version_id IS NULL OR ev.edit_version_id IS NULL')===0,'every edit has an exact current pointer');
$check($scalar('SELECT COUNT(*) FROM edit_versions ev LEFT JOIN edit_versions parent ON parent.edit_version_id=ev.parent_edit_version_id AND parent.edit_id=ev.edit_id WHERE ev.parent_edit_version_id IS NOT NULL AND parent.edit_version_id IS NULL')===0,'every non-root parent belongs to the same edit');
$check($scalar('SELECT COUNT(*) FROM edit_versions ev JOIN edits e ON e.edit_id=ev.edit_id JOIN projects p ON p.project_id=e.project_id LEFT JOIN generation_runs gr ON gr.generation_run_id=ev.generation_run_id WHERE ev.workspace_id<>p.workspace_id OR ev.project_id<>e.project_id OR ev.video_id<>e.video_id OR ev.clip_candidate_id<>e.clip_candidate_id OR (ev.generation_run_id IS NOT NULL AND (gr.project_id<>ev.project_id OR gr.video_id<>ev.video_id))')===0,'stored F37 core context has no relationship leaks');
$sourceCount=$scalar("SELECT COUNT(DISTINCT source_kind) FROM edit_versions WHERE source_kind IN ('manual','chat','regeneration','repair','undo','restore')");
$check($sourceCount===6,'all committed source kinds are distinguishable',"source_kinds={$sourceCount}");
$check($scalar('SELECT COUNT(*) FROM edit_version_qa_references qr LEFT JOIN edit_versions ev ON ev.edit_version_id=qr.edit_version_id WHERE ev.edit_version_id IS NULL')===0,'QA references attach only to immutable versions');
$check($scalar("SELECT COUNT(*) FROM schema_migrations WHERE migration_name='20260824_phase10_edit_history.sql'")===1,'phase-10 migration is recorded once');

$failed=count(array_filter($checks,static fn(array $row):bool=>!$row[0]));printf("%d/%d edit-history database component checks passed\n",count($checks)-$failed,count($checks));exit($failed?1:0);
