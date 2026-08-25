<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$pdo = Database::connection();
$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');

if ($method === 'GET') {
    $statement = $pdo->prepare(
        'SELECT p.project_id,p.name,p.objective,p.target_platform,p.videos_revision,pd.revision AS settings_revision,ps.status_key,p.updated_at,
                COUNT(pv.video_id) AS video_count,
                SUM(CASE WHEN pv.status=\'ready\' THEN 1 ELSE 0 END) AS ready_video_count
         FROM projects p
         INNER JOIN project_statuses ps ON ps.project_status_id = p.project_status_id
         INNER JOIN workspace_members wm ON wm.workspace_id = p.workspace_id
         INNER JOIN project_defaults pd ON pd.project_id=p.project_id
         LEFT JOIN project_videos pv ON pv.project_id=p.project_id AND pv.archived_at IS NULL
         WHERE wm.user_id = :user_id AND p.archived_at IS NULL
         GROUP BY p.project_id,p.name,p.objective,p.target_platform,p.videos_revision,pd.revision,ps.status_key,p.updated_at
         ORDER BY p.updated_at DESC LIMIT 100'
    );
    $statement->execute(['user_id' => currentUserId()]);
    Http::json(['projects' => $statement->fetchAll()]);
}

if ($method === 'POST') {
    currentUserId();
    Auth::requireCsrf();
    $body = Http::body();
    $name = Http::text($body, 'name', 160);
    $objective = Http::text($body, 'objective', 120, false);
    $platform = Http::text($body, 'target_platform', 40, false);
    $requestId = VideoContext::requestId($body['request_id'] ?? null);
    $workspaceId = filter_var($body['workspace_id'] ?? null, FILTER_VALIDATE_INT);
    if (!$workspaceId) Http::json(['error' => 'validation_error', 'field' => 'workspace_id'], 422);

    $pdo->beginTransaction();
    try {
        $member = $pdo->prepare('SELECT 1 FROM workspace_members WHERE workspace_id = :workspace_id AND user_id = :user_id');
        $member->execute(['workspace_id' => $workspaceId, 'user_id' => currentUserId()]);
        if (!$member->fetchColumn()) Http::json(['error' => 'forbidden'], 403);

        $existing = $pdo->prepare('SELECT project_id FROM projects WHERE created_by_user_id=? AND create_request_id=?');
        $existing->execute([currentUserId(),$requestId]);
        if ($existingId = $existing->fetchColumn()) {
            $pdo->commit();
            Http::json(['project_id'=>(int)$existingId,'status'=>'draft','request_id'=>$requestId,'idempotent_replay'=>true],200);
        }
        $statusId = (int)$pdo->query("SELECT project_status_id FROM project_statuses WHERE status_key = 'draft'")->fetchColumn();
        $insert = $pdo->prepare(
            'INSERT INTO projects (workspace_id, project_status_id, created_by_user_id, create_request_id, name, objective, target_platform)
             VALUES (:workspace_id, :status_id, :user_id, :request_id, :name, :objective, :platform)'
        );
        $insert->execute(['workspace_id'=>$workspaceId,'status_id'=>$statusId,'user_id'=>currentUserId(),'request_id'=>$requestId,'name'=>$name,'objective'=>$objective,'platform'=>$platform]);
        $projectId = (int)$pdo->lastInsertId();
        $pdo->prepare('INSERT INTO project_defaults(project_id,target_platform,objective,updated_by_user_id) VALUES(?,?,?,?)')->execute([$projectId,$platform ?: 'All platforms',$objective ?: 'Grow reach',currentUserId()]);
        $pdo->commit();
        Http::json(['project_id'=>$projectId,'status'=>'draft','request_id'=>$requestId,'idempotent_replay'=>false],201);
    } catch (PDOException $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        if ((string)$exception->getCode()==='23000') {
            $existing=$pdo->prepare('SELECT project_id FROM projects WHERE created_by_user_id=? AND create_request_id=?');
            $existing->execute([currentUserId(),$requestId]);
            if ($existingId=$existing->fetchColumn()) Http::json(['project_id'=>(int)$existingId,'status'=>'draft','request_id'=>$requestId,'idempotent_replay'=>true],200);
        }
        throw $exception;
    } catch (Throwable $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        throw $exception;
    }
}

header('Allow: GET, POST');
Http::json(['error' => 'method_not_allowed'], 405);
