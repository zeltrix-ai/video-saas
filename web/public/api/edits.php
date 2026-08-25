<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$pdo = Database::connection();

if ($method === 'GET') {
    $userId = currentUserId();
    $candidateId = filter_input(INPUT_GET, 'candidate_id', FILTER_VALIDATE_INT);
    if (!$candidateId) Http::json(['error'=>'validation_error','field'=>'candidate_id'], 422);
    $candidate = authorizedCandidate($pdo, (int)$candidateId, $userId);
    if (!$candidate) Http::json(['error'=>'not_found'], 404);
    $requestedVersionId = filter_input(INPUT_GET, 'version_id', FILTER_VALIDATE_INT) ?: null;
    $latest = $pdo->prepare(
        'SELECT e.edit_id,e.current_edit_version_id,ev.edit_version_id,ev.parent_edit_version_id,ev.restored_from_edit_version_id,ev.version_no,ev.source_kind,
                ev.state_snapshot,ev.duration_ms,es.source_start_ms,es.source_end_ms,ct.caption_track_id,ct.caption_style_id,ct.is_burned_in,ct.placement,
                ct.source_text_policy,ct.source_text_detected,ct.rendered_in_output,rj.status AS render_status,ro.media_asset_id AS output_asset_id,
                eat.media_asset_id AS music_asset_id,eat.mix_percent,eat.speech_ducking_enabled,music.original_filename AS music_filename,bsp.intensity AS beat_sync_strength
         FROM edits e INNER JOIN edit_versions ev ON ev.edit_id=e.edit_id AND ev.edit_version_id=COALESCE(?,e.current_edit_version_id)
         INNER JOIN edit_segments es ON es.edit_version_id=ev.edit_version_id AND es.sequence_no=1
         LEFT JOIN caption_tracks ct ON ct.edit_version_id=ev.edit_version_id
         LEFT JOIN edit_audio_tracks eat ON eat.edit_version_id=ev.edit_version_id AND eat.track_role=\'music\'
         LEFT JOIN media_assets music ON music.media_asset_id=eat.media_asset_id LEFT JOIN beat_sync_plans bsp ON bsp.edit_version_id=ev.edit_version_id
         LEFT JOIN render_jobs rj ON rj.edit_version_id=ev.edit_version_id
         LEFT JOIN render_outputs ro ON ro.render_job_id=rj.render_job_id AND ro.output_kind IN (\'preview\',\'video\')
         WHERE e.clip_candidate_id=? AND e.video_id=? ORDER BY rj.render_job_id DESC LIMIT 1'
    );
    $latest->execute([$requestedVersionId,$candidateId,$candidate['video_id']]);
    $edit = $latest->fetch() ?: null;
    if ($requestedVersionId && !$edit) Http::json(['error'=>'context_mismatch','message'=>'That edit version is outside the selected clip context.'], 409);
    $cues = []; $history = []; $draft = null;
    if ($edit) {
        $edit['state_snapshot'] = json_decode((string)$edit['state_snapshot'], true, 64, JSON_THROW_ON_ERROR);
        if ($edit['caption_track_id']) {
            $cueQuery = $pdo->prepare('SELECT caption_cue_id,sequence_no,start_ms,end_ms,cue_text,confidence FROM caption_cues WHERE caption_track_id=? ORDER BY sequence_no');
            $cueQuery->execute([$edit['caption_track_id']]);
            $cues = $cueQuery->fetchAll();
        }
        $history = EditHistoryService::history($pdo, (int)$edit['edit_id'], $userId);
        $draft = EditHistoryService::draft($pdo, (int)$edit['edit_id'], $userId);
    }
    Http::json(['candidate'=>$candidate,'edit'=>$edit,'caption_cues'=>$cues,'history'=>$history,'draft'=>$draft,
        'context'=>VideoContext::envelope($candidate,$userId,(int)$candidateId,$edit ? (int)$edit['edit_version_id'] : null)]);
}

if ($method === 'POST') {
    $userId = currentUserId();
    Auth::requireCsrf();
    $body = Http::body();
    foreach (['edit_id','edit_version_id','parent_edit_version_id','created_by_user_id','workspace_id','project_id','generation_run_id','processing_job_id','release_snapshot_id','policy_version_id','component_versions','version_checksum','source_kind'] as $untrusted) {
        if (array_key_exists($untrusted, $body)) Http::json(['error'=>'untrusted_context_field','field'=>$untrusted], 422);
    }
    $candidateId = filter_var($body['candidate_id'] ?? null, FILTER_VALIDATE_INT);
    if (!$candidateId) Http::json(['error'=>'validation_error','field'=>'candidate_id'], 422);
    $candidate = authorizedCandidate($pdo, (int)$candidateId, $userId);
    if (!$candidate) Http::json(['error'=>'not_found'], 404);
    requireSelectedVideo($pdo, $candidate, $body);
    $action = (string)($body['action'] ?? 'commit');
    if (!in_array($action, ['commit','save_draft','undo','restore'], true)) Http::json(['error'=>'validation_error','field'=>'action'], 422);
    $expectedParent = filter_var($body['expected_parent_edit_version_id'] ?? null, FILTER_VALIDATE_INT) ?: null;
    $currentQuery = $pdo->prepare('SELECT current_edit_version_id FROM edits WHERE clip_candidate_id=? AND video_id=?');
    $currentQuery->execute([$candidateId,$candidate['video_id']]);
    $current = $currentQuery->fetchColumn();
    if ($current !== false && $current !== null && $expectedParent === null) Http::json(['error'=>'validation_error','field'=>'expected_parent_edit_version_id','message'=>'Refresh and send the current parent version.'], 422);
    $requestId = VideoContext::requestId($body['request_id'] ?? null);
    try {
        if ($action === 'save_draft') {
            if ($expectedParent === null) Http::json(['error'=>'validation_error','field'=>'expected_parent_edit_version_id'], 422);
            $pdo->beginTransaction();
            $draft = EditHistoryService::saveDraft($pdo,$candidate,$userId,$expectedParent,$body);
            $pdo->commit();
            Http::json(['status'=>'draft_saved','committed'=>false,'draft'=>$draft,'edit_version_id'=>$expectedParent]);
        }
        if (in_array($action, ['undo','restore'], true)) {
            $targetVersion = filter_var($body['target_edit_version_id'] ?? null, FILTER_VALIDATE_INT);
            if ($expectedParent === null || !$targetVersion) Http::json(['error'=>'validation_error','field'=>'target_edit_version_id'], 422);
            $pdo->beginTransaction();
            $version = EditHistoryService::restore($pdo,$candidate,$userId,$expectedParent,(int)$targetVersion,$requestId,$action === 'undo');
            $job = enqueueRender($pdo,$candidate,$userId,$version,$requestId);
            $pdo->commit();
            Http::json($version + $job + ['status'=>'queued'], 202);
        }
        $state = buildCommittedState($pdo,$candidate,$body);
        $instruction = Http::text($body,'instruction',2000,false);
        $pdo->beginTransaction();
        $version = EditHistoryService::commit($pdo,$candidate,$userId,$expectedParent,$requestId,$state,'manual',false,'editor:manual','commit_edit',$instruction,$body['locks'] ?? []);
        if ($version['idempotent_replay']) {
            $existing = existingRender($pdo,(int)$version['edit_version_id']);
            $pdo->commit();
            Http::json($version + $existing + ['status'=>$existing['processing_job_id'] ? 'queued' : 'committed'], 200);
        }
        $job = enqueueRender($pdo,$candidate,$userId,$version,$requestId);
        $pdo->prepare("UPDATE projects p JOIN project_statuses ps ON ps.status_key='rendering' SET p.project_status_id=ps.project_status_id WHERE p.project_id=?")->execute([$candidate['project_id']]);
        $pdo->prepare("UPDATE clip_candidates SET status='editing' WHERE clip_candidate_id=?")->execute([$candidateId]);
        $pdo->commit();
        Http::json($version + $job + ['status'=>'queued'], 202);
    } catch (EditHistoryConflict $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        Http::json(['error'=>$exception->errorCode,'message'=>$exception->getMessage(),'current_edit_version_id'=>$exception->currentVersionId], 409);
    } catch (InvalidArgumentException $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        Http::json(['error'=>'validation_error','message'=>$exception->getMessage()], 422);
    } catch (Throwable $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        throw $exception;
    }
}

header('Allow: GET, POST');
Http::json(['error'=>'method_not_allowed'], 405);

function requireSelectedVideo(PDO $pdo, array $candidate, array $body): void
{
    $selectedVideoId = filter_var($body['video_id'] ?? null, FILTER_VALIDATE_INT) ?: null;
    if (!$selectedVideoId) {
        $activeCount = $pdo->prepare('SELECT COUNT(*) FROM project_videos WHERE project_id=? AND archived_at IS NULL');
        $activeCount->execute([$candidate['project_id']]);
        if ((int)$activeCount->fetchColumn() === 1) $selectedVideoId = (int)$candidate['video_id'];
    }
    if (!$selectedVideoId || (int)$selectedVideoId !== (int)$candidate['video_id']) Http::json(['error'=>'context_mismatch','message'=>'The clip is not part of the selected video.'], 409);
}

function buildCommittedState(PDO $pdo, array $candidate, array $body): array
{
    $startMs = filter_var($body['start_ms'] ?? $body['source_start_ms'] ?? null, FILTER_VALIDATE_INT);
    $endMs = filter_var($body['end_ms'] ?? $body['source_end_ms'] ?? null, FILTER_VALIDATE_INT);
    if ($startMs === false || $endMs === false || $startMs < 0 || $endMs <= $startMs || $endMs > (int)$candidate['source_duration_ms']) throw new InvalidArgumentException('Choose a positive interval inside the source video.');
    $captionsEnabled = filter_var($body['captions_enabled'] ?? true,FILTER_VALIDATE_BOOLEAN);
    $maxWords = max(1,min(8,(int)($body['caption_words_per_phrase'] ?? 4)));
    $transcript = $pdo->prepare(
        'SELECT ts.transcript_segment_id,ts.start_ms AS segment_start_ms,ts.end_ms AS segment_end_ms,ts.segment_text,ts.confidence AS segment_confidence,
                tw.start_ms AS word_start_ms,tw.end_ms AS word_end_ms,tw.word_text,tw.probability AS word_probability
         FROM analysis_runs ar INNER JOIN transcripts t ON t.analysis_run_id=ar.analysis_run_id INNER JOIN transcript_segments ts ON ts.transcript_id=t.transcript_id
         LEFT JOIN transcript_words tw ON tw.transcript_segment_id=ts.transcript_segment_id
         WHERE ar.project_id=? AND ar.video_id=? AND ar.status=\'succeeded\' AND ts.end_ms>? AND ts.start_ms<?
           AND t.transcript_id=(SELECT MAX(t2.transcript_id) FROM transcripts t2 INNER JOIN analysis_runs ar2 ON ar2.analysis_run_id=t2.analysis_run_id WHERE ar2.project_id=ar.project_id AND ar2.video_id=ar.video_id AND ar2.status=\'succeeded\')
         ORDER BY ts.sequence_no,tw.sequence_no'
    );
    $transcript->execute([$candidate['project_id'],$candidate['video_id'],$startMs,$endMs]);
    $cues = $captionsEnabled ? CaptionBuilder::fromTranscriptRows($transcript->fetchAll(),(int)$startMs,(int)$endMs,$maxWords) : [];
    $overrides = $body['caption_overrides'] ?? [];
    if (!is_array($overrides)) throw new InvalidArgumentException('Caption overrides must be an array.');
    $bySequence = [];
    foreach ($overrides as $override) {
        if (!is_array($override)) throw new InvalidArgumentException('Invalid caption override.');
        $sequence = filter_var($override['sequence_no'] ?? null,FILTER_VALIDATE_INT); $text = trim((string)($override['text'] ?? ''));
        if (!$sequence || $text === '' || mb_strlen($text) > 1000) throw new InvalidArgumentException('Invalid caption override.');
        $bySequence[(int)$sequence] = $text;
    }
    foreach ($cues as &$cue) if (isset($bySequence[$cue['sequence_no']])) $cue['text'] = $bySequence[$cue['sequence_no']];
    unset($cue);
    if (array_diff(array_keys($bySequence),array_column($cues,'sequence_no'))) throw new InvalidArgumentException('A corrected cue no longer matches this clip interval.');
    return ['source_start_ms'=>(int)$startMs,'source_end_ms'=>(int)$endMs,'hook_text'=>Http::text($body,'hook_text',500,false) ?? (string)$candidate['hook_text'],
        'captions_enabled'=>$captionsEnabled,'caption_style_id'=>(int)($body['caption_style_id'] ?? 1),'caption_placement'=>(string)($body['caption_placement'] ?? 'auto'),
        'source_text_policy'=>(string)($body['source_text_policy'] ?? 'auto'),'caption_cues'=>$cues,'reframe_mode'=>(string)($body['reframe_mode'] ?? 'auto'),
        'music_asset_id'=>$body['music_asset_id'] ?? null,'music_mix_percent'=>$body['music_mix_percent'] ?? 20,'speech_ducking_enabled'=>$body['speech_ducking_enabled'] ?? true,
        'beat_sync_strength'=>(string)($body['beat_sync_strength'] ?? 'balanced')];
}

function enqueueRender(PDO $pdo, array $candidate, int $userId, array $version, string $requestId): array
{
    $versionId = (int)$version['edit_version_id'];
    $jobType = (int)$pdo->query("SELECT job_type_id FROM job_types WHERE type_key='render'")->fetchColumn();
    $queued = (int)$pdo->query("SELECT job_status_id FROM job_statuses WHERE status_key='queued'")->fetchColumn();
    $context = VideoContext::envelope($candidate,$userId,(int)$candidate['clip_candidate_id'],$versionId,$requestId);
    $config = json_encode(['edit_version_id'=>$versionId,'beat_sync_strength'=>$version['state']['beat_sync_strength'],'context'=>$context],JSON_THROW_ON_ERROR);
    $job = $pdo->prepare("INSERT INTO processing_jobs(project_id,video_id,release_snapshot_id,job_type_id,job_status_id,requested_by_user_id,request_id,context_schema_version,stage_key,input_config) VALUES(?,?,?,?,?,?,?,'context-envelope.v1','queued',?)");
    $job->execute([$candidate['project_id'],$candidate['video_id'],$candidate['release_snapshot_id'],$jobType,$queued,$userId,$requestId,$config]);
    $jobId = (int)$pdo->lastInsertId(); JobService::recordSubmission($pdo,$jobId,$userId,'render');
    $render = $pdo->prepare("INSERT INTO render_jobs(project_id,video_id,edit_version_id,render_preset_id,processing_job_id,release_snapshot_id,status) VALUES(?,?,?,1,?,?,'queued')");
    $render->execute([$candidate['project_id'],$candidate['video_id'],$versionId,$jobId,$candidate['release_snapshot_id']]);
    $renderJobId = (int)$pdo->lastInsertId();
    $pdo->prepare('UPDATE processing_jobs SET input_config=? WHERE processing_job_id=?')->execute([json_encode(['edit_version_id'=>$versionId,'render_job_id'=>$renderJobId,'beat_sync_strength'=>$version['state']['beat_sync_strength'],'context'=>$context],JSON_THROW_ON_ERROR),$jobId]);
    EditHistoryService::addQaReference($pdo,$versionId,'processing_job',$jobId,$userId,['purpose'=>'render']);
    EditHistoryService::addQaReference($pdo,$versionId,'render_job',$renderJobId,$userId,['status'=>'queued']);
    return ['project_id'=>(int)$candidate['project_id'],'video_id'=>(int)$candidate['video_id'],'processing_job_id'=>$jobId,'render_job_id'=>$renderJobId,'request_id'=>$requestId,'context'=>$context];
}

function existingRender(PDO $pdo, int $versionId): array
{
    $query = $pdo->prepare('SELECT processing_job_id,render_job_id FROM render_jobs WHERE edit_version_id=? ORDER BY render_job_id DESC LIMIT 1');
    $query->execute([$versionId]); $row = $query->fetch() ?: [];
    return ['processing_job_id'=>isset($row['processing_job_id']) ? (int)$row['processing_job_id'] : null,'render_job_id'=>isset($row['render_job_id']) ? (int)$row['render_job_id'] : null];
}

function authorizedCandidate(PDO $pdo, int $candidateId, int $userId): ?array
{
    $statement = $pdo->prepare(
        'SELECT c.clip_candidate_id,c.title,gr.generation_run_id,gr.processing_job_id AS generation_processing_job_id,gr.release_snapshot_id,rs.manifest_checksum AS release_manifest_checksum,gr.policy_version_id,gr.project_id,gr.video_id,
                p.workspace_id,css.media_asset_id,css.media_asset_id AS source_asset_id,ma.duration_ms AS source_duration_ms,css.source_start_ms,css.source_end_ms,
                h.hook_text,t.language_code,rs.guideline_version_id,gss.project_defaults_revision
         FROM clip_candidates c INNER JOIN generation_runs gr ON gr.generation_run_id=c.generation_run_id INNER JOIN projects p ON p.project_id=gr.project_id
         INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id INNER JOIN clip_source_segments css ON css.clip_candidate_id=c.clip_candidate_id AND css.sequence_no=1
         INNER JOIN project_videos pv ON pv.video_id=gr.video_id AND pv.project_id=gr.project_id AND pv.media_asset_id=css.media_asset_id AND pv.archived_at IS NULL
         INNER JOIN media_assets ma ON ma.media_asset_id=css.media_asset_id LEFT JOIN candidate_hooks h ON h.clip_candidate_id=c.clip_candidate_id AND h.is_selected=TRUE
         LEFT JOIN analysis_runs ar ON ar.project_id=gr.project_id AND ar.video_id=gr.video_id AND ar.status=\'succeeded\' LEFT JOIN transcripts t ON t.analysis_run_id=ar.analysis_run_id
         LEFT JOIN release_snapshots rs ON rs.release_snapshot_id=gr.release_snapshot_id LEFT JOIN generation_setting_snapshots gss ON gss.generation_run_id=gr.generation_run_id
         WHERE c.clip_candidate_id=? AND wm.user_id=? ORDER BY t.transcript_id DESC LIMIT 1'
    );
    $statement->execute([$candidateId,$userId]); $row = $statement->fetch();
    return $row ?: null;
}
