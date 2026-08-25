<?php
declare(strict_types=1);

require_once dirname(__DIR__, 2) . '/web/src/bootstrap.php';

$pdo = Database::connection();
$checks = [];
$check = static function (bool $pass, string $name, string $detail = '') use (&$checks): void {
    $checks[] = [$pass, $name];
    fwrite($pass ? STDOUT : STDERR, ($pass ? 'PASS ' : 'FAIL ') . $name . ($detail !== '' ? " · {$detail}" : '') . PHP_EOL);
};
$scalar = static fn (string $sql): int => (int) $pdo->query($sql)->fetchColumn();

$tables = ['edit_plans','edit_plan_actions','edit_plan_executions','edit_plan_events','specialist_pipeline_runs','specialist_stage_runs','specialist_stage_cache','pipeline_qa_handoffs'];
$tableCount = $scalar("SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('" . implode("','", $tables) . "')");
$check($tableCount === count($tables), 'all F36 and F38 stores are migrated', "tables={$tableCount}");
$check($scalar("SELECT COUNT(*) FROM job_types WHERE type_key='specialist_pipeline'") === 1, 'specialist pipeline uses the authoritative F58 job type');
$check($scalar("SELECT COUNT(*) FROM job_stage_policies jsp JOIN job_types jt ON jt.job_type_id=jsp.job_type_id WHERE jt.type_key='specialist_pipeline' AND jsp.policy_version='job-policy.v1'") === 14, 'specialist pipeline has complete F58 stage policies');
$check($scalar("SELECT COUNT(*) FROM job_stage_policies jsp JOIN job_types jt ON jt.job_type_id=jsp.job_type_id WHERE jt.type_key='specialist_pipeline' AND (jsp.timeout_seconds<1 OR jsp.max_attempts<1 OR jsp.cancellation_mode='' OR jsp.resource_limits IS NULL OR NOT JSON_VALID(jsp.resource_limits))") === 0, 'every stage policy defines timeout attempts cancellation and resources');
$schemaSql = file_get_contents(dirname(__DIR__, 2) . '/database/schema.sql') ?: '';
$triggerCount = 0;
foreach (['trg_edit_plan_actions_immutable','trg_edit_plan_executions_immutable','trg_edit_plan_events_immutable'] as $triggerName) {
    $triggerCount += str_contains($schemaSql, "CREATE TRIGGER {$triggerName}") ? 1 : 0;
}
$check($triggerCount === 3, 'canonical schema declares immutable plan action execution and audit facts', "triggers={$triggerCount}");
$check($scalar("SELECT COUNT(*) FROM schema_migrations WHERE migration_name IN ('20260824_phase12_edit_plans_specialist_pipeline.sql','20260824_phase12_1_edit_plan_base_state.sql')") === 2, 'phase-12 migrations are recorded exactly once');
$check($scalar("SELECT COUNT(*) FROM specialist_pipeline_runs spr JOIN projects p ON p.project_id=spr.project_id JOIN project_videos pv ON pv.video_id=spr.video_id AND pv.project_id=spr.project_id WHERE spr.workspace_id<>p.workspace_id OR spr.media_asset_id<>pv.media_asset_id") === 0, 'pipeline run context has no project video workspace leaks');
$check($scalar("SELECT COUNT(*) FROM specialist_stage_runs ssr JOIN specialist_pipeline_runs spr ON spr.specialist_pipeline_run_id=ssr.specialist_pipeline_run_id WHERE JSON_UNQUOTE(JSON_EXTRACT(ssr.output_data,'$.context.video_id')) IS NOT NULL AND CAST(JSON_UNQUOTE(JSON_EXTRACT(ssr.output_data,'$.context.video_id')) AS UNSIGNED)<>spr.video_id") === 0, 'persisted stage output has no video-context leaks');
$check($scalar("SELECT COUNT(*) FROM specialist_stage_cache c JOIN projects p ON p.project_id=c.project_id JOIN project_videos pv ON pv.video_id=c.video_id AND pv.project_id=c.project_id WHERE c.workspace_id<>p.workspace_id OR c.media_asset_id<>pv.media_asset_id OR c.invalidated_at IS NULL AND LENGTH(c.cache_key)<>64") === 0, 'cache identities remain exact and scoped');
$check($scalar("SELECT COUNT(*) FROM edit_plans ep JOIN projects p ON p.project_id=ep.project_id JOIN project_videos pv ON pv.video_id=ep.video_id AND pv.project_id=ep.project_id WHERE ep.workspace_id<>p.workspace_id OR ep.media_asset_id<>pv.media_asset_id OR JSON_UNQUOTE(JSON_EXTRACT(ep.exact_context,'$.video_id'))<>CAST(ep.video_id AS CHAR)") === 0, 'edit-plan trusted context has no relationship leaks');
$check($scalar("SELECT COUNT(*) FROM edit_plan_executions epe JOIN edit_plans ep ON ep.edit_plan_id=epe.edit_plan_id WHERE epe.workspace_id<>ep.workspace_id OR (epe.edit_version_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM edit_versions ev WHERE ev.edit_version_id=epe.edit_version_id AND ev.project_id=ep.project_id AND ev.video_id=ep.video_id))") === 0, 'plan side effects preserve F45 and F37 relationships');

$failed = count(array_filter($checks, static fn (array $row): bool => !$row[0]));
printf("%d/%d F36/F38 database component checks passed\n", count($checks) - $failed, count($checks));
exit($failed ? 1 : 0);
