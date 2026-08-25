<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/src/bootstrap.php';

Http::requireMethod('POST');
$userId=currentUserId(); Auth::requireCsrf(); $body=Http::body();
$projectId=filter_var($body['project_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
$videoId=filter_var($body['video_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
$pdo=Database::connection();
if ($projectId && !$videoId) {
    $legacy=$pdo->prepare('SELECT EXISTS(SELECT 1 FROM projects WHERE project_id=? AND archived_at IS NULL),EXISTS(SELECT 1 FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL)');
    $legacy->execute([$projectId,$projectId,$userId]); $row=$legacy->fetch(PDO::FETCH_NUM);
    if ($row && (int)$row[0]===1 && (int)$row[1]===0) Http::json(['error'=>'forbidden'],403);
}
$video=VideoContext::resolve($pdo,$userId,$projectId ? (int)$projectId : null,$videoId ? (int)$videoId : null);
$requestId=VideoContext::requestId($body['request_id'] ?? null);
$pdo->beginTransaction();
try {
    $result=GenerationService::create($pdo,$userId,$video,$requestId,$body); $pdo->commit();
    $result['context']=VideoContext::envelope($video,$userId,null,null,$requestId);
    Http::json($result,$result['idempotent_replay'] ? (in_array($result['status'],['queued','running'],true) ? 202 : 200) : 202);
} catch(InvalidArgumentException $exception) {
    if($pdo->inTransaction()) $pdo->rollBack(); $field=$exception->getMessage();
    Http::json(['error'=>'validation_error','field'=>$field,'message'=>$field==='candidate_count' ? 'The MVP maximum is 5 clips.' : 'Generation settings are invalid.'],422);
} catch(DomainException $exception) {
    if($pdo->inTransaction()) $pdo->rollBack(); Http::json(['error'=>$exception->getMessage()],409);
} catch(Throwable $exception) {
    if($pdo->inTransaction()) $pdo->rollBack(); throw $exception;
}
