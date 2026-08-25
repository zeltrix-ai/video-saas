<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$pdo=Database::connection();
$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');
if($method==='GET'){
    $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT);
    if(!$projectId)Http::json(['error'=>'validation_error','field'=>'project_id'],422);
    requireProjectAccess($pdo,(int)$projectId,currentUserId());
    $query=$pdo->prepare('SELECT pc.project_comment_id,pc.parent_comment_id,pc.body,pc.timeline_ms,pc.created_at,pc.resolved_at,u.user_id,u.display_name,u.avatar_url FROM project_comments pc INNER JOIN users u ON u.user_id=pc.user_id WHERE pc.project_id=? ORDER BY pc.created_at');
    $query->execute([$projectId]);
    Http::json(['comments'=>$query->fetchAll()]);
}
if($method==='POST'){
    Auth::requireCsrf();
    $body=Http::body();
    $projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT);
    if(!$projectId)Http::json(['error'=>'validation_error','field'=>'project_id'],422);
    requireProjectAccess($pdo,(int)$projectId,currentUserId());
    $comment=Http::text($body,'body',5000);
    $timeline=isset($body['timeline_ms'])?filter_var($body['timeline_ms'],FILTER_VALIDATE_INT):null;
    if($timeline===false||($timeline!==null&&$timeline<0))Http::json(['error'=>'validation_error','field'=>'timeline_ms'],422);
    $parent=filter_var($body['parent_comment_id']??null,FILTER_VALIDATE_INT)?:null;
    if($parent){$check=$pdo->prepare('SELECT 1 FROM project_comments WHERE project_comment_id=? AND project_id=?');$check->execute([$parent,$projectId]);if(!$check->fetchColumn())Http::json(['error'=>'validation_error','field'=>'parent_comment_id'],422);}
    $insert=$pdo->prepare('INSERT INTO project_comments(project_id,user_id,parent_comment_id,body,timeline_ms) VALUES(?,?,?,?,?)');
    $insert->execute([$projectId,currentUserId(),$parent,$comment,$timeline]);
    Http::json(['project_comment_id'=>(int)$pdo->lastInsertId()],201);
}
if($method==='PATCH'){
    Auth::requireCsrf();
    $body=Http::body();
    $commentId=filter_var($body['comment_id']??null,FILTER_VALIDATE_INT);
    if(!$commentId)Http::json(['error'=>'validation_error'],422);
    $update=$pdo->prepare('UPDATE project_comments pc INNER JOIN projects p ON p.project_id=pc.project_id INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id SET pc.resolved_at=IF(?=1,UTC_TIMESTAMP(3),NULL) WHERE pc.project_comment_id=? AND wm.user_id=?');
    $update->execute([(bool)($body['resolved']??true),$commentId,currentUserId()]);
    if(!$update->rowCount())Http::json(['error'=>'not_found'],404);
    Http::json(['status'=>'updated']);
}
header('Allow: GET, POST, PATCH');Http::json(['error'=>'method_not_allowed'],405);

function requireProjectAccess(PDO $pdo,int $projectId,int $userId):void{
    $access=$pdo->prepare('SELECT 1 FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=?');$access->execute([$projectId,$userId]);if(!$access->fetchColumn())Http::json(['error'=>'not_found'],404);
}
