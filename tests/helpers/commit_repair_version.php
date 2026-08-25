<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/web/src/bootstrap.php';

if ($argc !== 5) {
    fwrite(STDERR, "usage: commit_repair_version.php <candidate-id> <actor-user-id> <expected-parent-id> <request-id>\n");
    exit(2);
}
[$script,$candidateId,$actorUserId,$expectedParentId,$requestId] = $argv;
$pdo = Database::connection();
$candidateQuery = $pdo->prepare(
    'SELECT c.clip_candidate_id,c.title,gr.generation_run_id,gr.processing_job_id AS generation_processing_job_id,gr.policy_version_id,gr.project_id,gr.video_id,
            p.workspace_id,css.media_asset_id AS source_asset_id,ma.duration_ms AS source_duration_ms,h.hook_text,t.language_code,
            cg.current_guideline_version_id AS guideline_version_id,gss.project_defaults_revision
     FROM clip_candidates c JOIN generation_runs gr ON gr.generation_run_id=c.generation_run_id JOIN projects p ON p.project_id=gr.project_id
     JOIN workspace_members wm ON wm.workspace_id=p.workspace_id AND wm.user_id=? JOIN clip_source_segments css ON css.clip_candidate_id=c.clip_candidate_id AND css.sequence_no=1
     JOIN project_videos pv ON pv.video_id=gr.video_id AND pv.project_id=gr.project_id AND pv.media_asset_id=css.media_asset_id AND pv.archived_at IS NULL
     JOIN media_assets ma ON ma.media_asset_id=css.media_asset_id LEFT JOIN candidate_hooks h ON h.clip_candidate_id=c.clip_candidate_id AND h.is_selected=TRUE
     LEFT JOIN analysis_runs ar ON ar.project_id=gr.project_id AND ar.video_id=gr.video_id AND ar.status=\'succeeded\' LEFT JOIN transcripts t ON t.analysis_run_id=ar.analysis_run_id
     LEFT JOIN campaign_guidelines cg ON cg.project_id=gr.project_id LEFT JOIN generation_setting_snapshots gss ON gss.generation_run_id=gr.generation_run_id
     WHERE c.clip_candidate_id=? ORDER BY t.transcript_id DESC LIMIT 1'
);
$candidateQuery->execute([(int)$actorUserId,(int)$candidateId]);
$candidate = $candidateQuery->fetch();
if (!$candidate) { fwrite(STDERR, "candidate not authorized\n"); exit(3); }
$stateQuery = $pdo->prepare('SELECT ev.state_snapshot FROM edits e JOIN edit_versions ev ON ev.edit_version_id=e.current_edit_version_id WHERE e.clip_candidate_id=? AND e.video_id=?');
$stateQuery->execute([(int)$candidateId,(int)$candidate['video_id']]);
$state = json_decode((string)$stateQuery->fetchColumn(), true, 64, JSON_THROW_ON_ERROR);
$state['hook_text'] = trim((string)$state['hook_text']) . ' [bounded repair]';

$pdo->beginTransaction();
try {
    $version = EditHistoryService::commit($pdo,$candidate,(int)$actorUserId,(int)$expectedParentId,(string)$requestId,$state,'repair',true,'system:clipguard-repair','bounded_repair','Repair fixture changes only the affected hook property.',[] ,null,'system');
    EditHistoryService::addQaReference($pdo,(int)$version['edit_version_id'],'repair_attempt',(int)$version['edit_version_id'],(int)$actorUserId,['fixture'=>'bounded_repair']);
    $pdo->commit();
    echo json_encode($version, JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES), PHP_EOL;
} catch (Throwable $exception) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    fwrite(STDERR, $exception->getMessage() . PHP_EOL);
    exit(1);
}
