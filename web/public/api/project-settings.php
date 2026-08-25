<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/src/bootstrap.php';
$pdo=Database::connection(); $userId=currentUserId(); $method=strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
if ($method==='GET') {
    $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT) ?: null; $videoId=filter_input(INPUT_GET,'video_id',FILTER_VALIDATE_INT) ?: null;
    if (!$projectId) Http::json(['error'=>'validation_error','field'=>'project_id'],422);
    $access=$pdo->prepare('SELECT 1 FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL'); $access->execute([$projectId,$userId]);
    if(!$access->fetchColumn()) Http::json(['error'=>'not_found'],404);
    $defaults=$pdo->prepare('SELECT revision,target_platform,objective,min_duration_ms,max_duration_ms,edit_intensity FROM project_defaults WHERE project_id=?'); $defaults->execute([$projectId]); $defaultRow=$defaults->fetch();
    if(!$videoId) Http::json(['project_id'=>(int)$projectId,'defaults'=>$defaultRow]);
    $video=VideoContext::resolve($pdo,$userId,(int)$projectId,(int)$videoId);
    $effective=ProjectSettings::effective($pdo,(int)$video['project_id'],(int)$video['video_id']); $effective['defaults']=$defaultRow;
    Http::json($effective);
}
if ($method==='PATCH') {
    Auth::requireCsrf(); $body=Http::body(); $action=(string)($body['action'] ?? 'defaults');
    $projectId=filter_var($body['project_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
    if (!$projectId) Http::json(['error'=>'validation_error','field'=>'project_id'],422);
    $access=$pdo->prepare('SELECT 1 FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL'); $access->execute([$projectId,$userId]);
    if (!$access->fetchColumn()) Http::json(['error'=>'not_found'],404);
    try {
        if ($action==='defaults') {
            $values=ProjectSettings::normalize(is_array($body['settings'] ?? null) ? $body['settings'] : [],true);
            if (!$values) Http::json(['error'=>'validation_error','field'=>'settings'],422);
            $expected=filter_var($body['expected_revision'] ?? null,FILTER_VALIDATE_INT);
            $pdo->beginTransaction(); $current=$pdo->prepare('SELECT * FROM project_defaults WHERE project_id=? FOR UPDATE'); $current->execute([$projectId]); $defaults=$current->fetch();
            if (!$defaults) throw new RuntimeException('Project defaults are missing.');
            if ($expected && (int)$defaults['revision'] !== (int)$expected) { $pdo->rollBack(); Http::json(['error'=>'stale_settings','current_revision'=>(int)$defaults['revision']],409); }
            $merged=ProjectSettings::normalize(array_merge($defaults,$values),false);
            $pdo->prepare('UPDATE project_defaults SET revision=revision+1,target_platform=?,objective=?,min_duration_ms=?,max_duration_ms=?,edit_intensity=?,updated_by_user_id=? WHERE project_id=?')->execute([$merged['target_platform'],$merged['objective'],$merged['min_duration_ms'],$merged['max_duration_ms'],$merged['edit_intensity'],$userId,$projectId]);
            $pdo->prepare('UPDATE projects SET objective=?,target_platform=? WHERE project_id=?')->execute([$merged['objective'],$merged['target_platform'],$projectId]); $pdo->commit();
        } else {
            $videoId=filter_var($body['video_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
            if (!$videoId) Http::json(['error'=>'validation_error','field'=>'video_id'],422);
            VideoContext::resolve($pdo,$userId,(int)$projectId,(int)$videoId); $key=(string)($body['setting_key'] ?? '');
            if (!in_array($key,ProjectSettings::KEYS,true)) Http::json(['error'=>'validation_error','field'=>'setting_key'],422);
            if ($action==='override') {
                $normalized=ProjectSettings::normalize([$key=>$body['value'] ?? null],true);
                $pdo->prepare('INSERT INTO project_video_setting_overrides(video_id,setting_key,value_json,updated_by_user_id) VALUES(?,?,?,?) ON DUPLICATE KEY UPDATE value_json=VALUES(value_json),updated_by_user_id=VALUES(updated_by_user_id)')->execute([$videoId,$key,json_encode($normalized[$key],JSON_THROW_ON_ERROR),$userId]);
            } elseif ($action==='reset') $pdo->prepare('DELETE FROM project_video_setting_overrides WHERE video_id=? AND setting_key=?')->execute([$videoId,$key]);
            else Http::json(['error'=>'validation_error','field'=>'action'],422);
        }
    } catch (InvalidArgumentException $exception) { if ($pdo->inTransaction()) $pdo->rollBack(); Http::json(['error'=>'validation_error','field'=>$exception->getMessage()],422); }
      catch (Throwable $exception) { if ($pdo->inTransaction()) $pdo->rollBack(); throw $exception; }
    $videoId=filter_var($body['video_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
    if ($videoId) Http::json(ProjectSettings::effective($pdo,(int)$projectId,(int)$videoId));
    $statement=$pdo->prepare('SELECT revision,target_platform,objective,min_duration_ms,max_duration_ms,edit_intensity FROM project_defaults WHERE project_id=?'); $statement->execute([$projectId]);
    Http::json(['project_id'=>(int)$projectId,'defaults'=>$statement->fetch()]);
}
header('Allow: GET, PATCH'); Http::json(['error'=>'method_not_allowed'],405);
