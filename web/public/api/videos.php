<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$pdo = Database::connection();
$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$userId = currentUserId();

if ($method === 'GET') {
    $projectId = filter_input(INPUT_GET, 'project_id', FILTER_VALIDATE_INT) ?: null;
    $videoId = filter_input(INPUT_GET, 'video_id', FILTER_VALIDATE_INT) ?: null;
    if (!$projectId && !$videoId) Http::json(['error' => 'validation_error', 'field' => 'project_id'], 422);
    if ($videoId) {
        $selected = VideoContext::resolve($pdo, $userId, $projectId ? (int)$projectId : null, (int)$videoId);
        $projectId = $selected['project_id'];
    } else {
        $access = $pdo->prepare('SELECT 1 FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL');
        $access->execute([(int)$projectId, $userId]);
        if (!$access->fetchColumn()) Http::json(['error' => 'not_found'], 404);
    }
    Http::json(['project_id'=>(int)$projectId,'project_revision'=>projectRevision($pdo,(int)$projectId),'videos'=>listVideos($pdo,(int)$projectId,$userId)]);
}

if ($method === 'PATCH') {
    Auth::requireCsrf();
    $body = Http::body();
    $action = (string)($body['action'] ?? 'settings');
    $projectId = filter_var($body['project_id'] ?? null, FILTER_VALIDATE_INT) ?: null;
    $videoId = filter_var($body['video_id'] ?? null, FILTER_VALIDATE_INT) ?: null;

    if ($action === 'reorder') {
        if (!$projectId) Http::json(['error' => 'validation_error', 'field' => 'project_id'], 422);
        $access = $pdo->prepare('SELECT p.videos_revision FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL');
        $access->execute([$projectId, $userId]);
        $revision=$access->fetchColumn();
        if ($revision===false) Http::json(['error' => 'not_found'], 404);
        $expected=filter_var($body['expected_project_revision'] ?? null,FILTER_VALIDATE_INT);
        if($expected!==false && $expected!==null && (int)$expected!==(int)$revision) Http::json(['error'=>'stale_project_videos','current_revision'=>(int)$revision],409);
        $ordered = $body['ordered_video_ids'] ?? null;
        if (!is_array($ordered) || !$ordered) Http::json(['error' => 'validation_error', 'field' => 'ordered_video_ids'], 422);
        $ordered = array_values(array_unique(array_map('intval', $ordered)));
        $current = array_column(listVideos($pdo, (int)$projectId, $userId), 'video_id');
        sort($current);
        $check = $ordered;
        sort($check);
        if ($check !== $current) Http::json(['error' => 'context_mismatch', 'message' => 'Reorder must contain each active project video exactly once.'], 409);
        $pdo->beginTransaction();
        try {
            $lock=$pdo->prepare('SELECT videos_revision FROM projects WHERE project_id=? FOR UPDATE'); $lock->execute([$projectId]); $lockedRevision=(int)$lock->fetchColumn();
            if($expected!==false && $expected!==null && (int)$expected!==$lockedRevision) { $pdo->rollBack(); Http::json(['error'=>'stale_project_videos','current_revision'=>$lockedRevision],409); }
            $update = $pdo->prepare('UPDATE project_videos SET sort_order=? WHERE video_id=? AND project_id=?');
            foreach ($ordered as $index => $id) $update->execute([$index, $id, $projectId]);
            $pdo->prepare('UPDATE projects SET videos_revision=videos_revision+1 WHERE project_id=?')->execute([$projectId]);
            $pdo->commit();
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $exception;
        }
        Http::json(['project_id'=>(int)$projectId,'project_revision'=>projectRevision($pdo,(int)$projectId),'videos'=>listVideos($pdo,(int)$projectId,$userId)]);
    }

    if (!$videoId) Http::json(['error' => 'validation_error', 'field' => 'video_id'], 422);
    $video = VideoContext::resolve($pdo, $userId, $projectId ? (int)$projectId : null, (int)$videoId);
    if ($action === 'rename') {
        $name = Http::text($body, 'name', 160);
        $pdo->prepare('UPDATE project_videos SET name=? WHERE video_id=?')->execute([$name, $videoId]);
    } elseif ($action === 'settings') {
        $mode = (string)($body['clip_count_mode'] ?? 'fixed');
        if (!in_array($mode, ['fixed','ai'], true)) Http::json(['error' => 'validation_error', 'field' => 'clip_count_mode'], 422);
        $count = $mode === 'ai' ? 5 : (int)($body['requested_clip_count'] ?? 3);
        if ($mode === 'fixed' && !in_array($count, [1,3,5], true)) Http::json(['error' => 'validation_error', 'field' => 'requested_clip_count', 'message' => 'Choose 1, up to 3, or up to 5 clips.'], 422);
        $pdo->prepare('UPDATE project_videos SET clip_count_mode=?,requested_clip_count=? WHERE video_id=?')->execute([$mode, $count, $videoId]);
    } elseif ($action === 'archive') {
        $pdo->beginTransaction();
        try {
            $pdo->prepare('SELECT videos_revision FROM projects WHERE project_id=? FOR UPDATE')->execute([(int)$video['project_id']]);
            $locked=$pdo->prepare('SELECT archived_at FROM project_videos WHERE video_id=? AND project_id=? FOR UPDATE'); $locked->execute([$videoId,(int)$video['project_id']]);
            if($locked->fetchColumn()!==null) { $pdo->rollBack(); Http::json(['error'=>'video_already_archived'],409); }
            $busy=$pdo->prepare("SELECT 1 FROM processing_jobs j INNER JOIN job_statuses js ON js.job_status_id=j.job_status_id WHERE j.video_id=? AND js.status_key IN ('queued','running') LIMIT 1"); $busy->execute([$videoId]);
            if($busy->fetchColumn()) { $pdo->rollBack(); Http::json(['error'=>'video_has_active_jobs','message'=>'Wait for or cancel active work before removing this video.'],409); }
            $pdo->prepare("UPDATE project_videos SET status='archived',archived_at=UTC_TIMESTAMP(3) WHERE video_id=?")->execute([$videoId]);
            $pdo->prepare('UPDATE projects SET videos_revision=videos_revision+1 WHERE project_id=?')->execute([(int)$video['project_id']]);
            $pdo->commit();
        } catch(Throwable $exception) { if($pdo->inTransaction()) $pdo->rollBack(); throw $exception; }
    } else {
        Http::json(['error' => 'validation_error', 'field' => 'action'], 422);
    }
    Http::json(['project_id'=>(int)$video['project_id'],'project_revision'=>projectRevision($pdo,(int)$video['project_id']),'videos'=>listVideos($pdo,(int)$video['project_id'],$userId)]);
}

header('Allow: GET, PATCH');
Http::json(['error' => 'method_not_allowed'], 405);

function listVideos(PDO $pdo, int $projectId, int $userId): array
{
    $statement = $pdo->prepare(
        "SELECT pv.video_id,pv.project_id,pv.media_asset_id,pv.name,pv.sort_order,pv.clip_count_mode,pv.requested_clip_count,pv.status,
                ma.original_filename,ma.duration_ms,ma.width_px,ma.height_px,
                (SELECT j.processing_job_id FROM processing_jobs j WHERE j.video_id=pv.video_id ORDER BY j.processing_job_id DESC LIMIT 1) AS latest_job_id,
                (SELECT js.status_key FROM processing_jobs j INNER JOIN job_statuses js ON js.job_status_id=j.job_status_id WHERE j.video_id=pv.video_id ORDER BY j.processing_job_id DESC LIMIT 1) AS latest_job_status,
                (SELECT j.progress_percent FROM processing_jobs j WHERE j.video_id=pv.video_id ORDER BY j.processing_job_id DESC LIMIT 1) AS latest_progress
         FROM project_videos pv
         INNER JOIN projects p ON p.project_id=pv.project_id AND p.archived_at IS NULL
         INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id
         INNER JOIN media_assets ma ON ma.media_asset_id=pv.media_asset_id AND ma.deleted_at IS NULL
         WHERE pv.project_id=? AND wm.user_id=? AND pv.archived_at IS NULL
         ORDER BY pv.sort_order,pv.video_id"
    );
    $statement->execute([$projectId, $userId]);
    return array_map(static function (array $row): array {
        foreach (['video_id','project_id','media_asset_id','sort_order','requested_clip_count','duration_ms','width_px','height_px','latest_job_id'] as $key) {
            if ($row[$key] !== null) $row[$key] = (int)$row[$key];
        }
        if ($row['latest_progress'] !== null) $row['latest_progress'] = (float)$row['latest_progress'];
        return $row;
    }, $statement->fetchAll());
}

function projectRevision(PDO $pdo,int $projectId): int
{
    $statement=$pdo->prepare('SELECT videos_revision FROM projects WHERE project_id=?'); $statement->execute([$projectId]);
    return (int)$statement->fetchColumn();
}
