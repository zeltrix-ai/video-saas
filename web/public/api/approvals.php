<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$pdo=Database::connection();$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');
if($method==='GET'){
    $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT);if(!$projectId)Http::json(['error'=>'validation_error'],422);
    $query=$pdo->prepare('SELECT ar.approval_request_id,ar.status,ar.requested_at,ar.decided_at,requester.display_name AS requested_by,reviewer.display_name AS reviewer FROM approval_requests ar INNER JOIN projects p ON p.project_id=ar.project_id INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id INNER JOIN users requester ON requester.user_id=ar.requested_by_user_id INNER JOIN users reviewer ON reviewer.user_id=ar.reviewer_user_id WHERE ar.project_id=? AND wm.user_id=? ORDER BY ar.requested_at DESC');
    $query->execute([$projectId,currentUserId()]);Http::json(['approvals'=>$query->fetchAll()]);
}
if($method==='POST'){
    Auth::requireCsrf();$body=Http::body();$projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT);$reviewerId=filter_var($body['reviewer_user_id']??null,FILTER_VALIDATE_INT);
    if(!$projectId||!$reviewerId)Http::json(['error'=>'validation_error'],422);
    $member=$pdo->prepare('SELECT p.name FROM projects p INNER JOIN workspace_members me ON me.workspace_id=p.workspace_id AND me.user_id=? INNER JOIN workspace_members reviewer ON reviewer.workspace_id=p.workspace_id AND reviewer.user_id=? WHERE p.project_id=?');$member->execute([currentUserId(),$reviewerId,$projectId]);$projectName=$member->fetchColumn();if(!$projectName)Http::json(['error'=>'forbidden'],403);
    $pdo->beginTransaction();try{$pdo->prepare('INSERT INTO approval_requests(project_id,requested_by_user_id,reviewer_user_id) VALUES(?,?,?)')->execute([$projectId,currentUserId(),$reviewerId]);$approvalId=(int)$pdo->lastInsertId();$pdo->prepare("INSERT INTO notifications(user_id,project_id,notification_kind,title,body) VALUES(?,?,'approval_requested','Review requested',?)")->execute([$reviewerId,$projectId,"Review requested for {$projectName}"]);$pdo->commit();Http::json(['approval_request_id'=>$approvalId,'status'=>'pending'],201);}catch(Throwable $e){if($pdo->inTransaction())$pdo->rollBack();throw $e;}
}
if($method==='PATCH'){
    Auth::requireCsrf();$body=Http::body();$approvalId=filter_var($body['approval_request_id']??null,FILTER_VALIDATE_INT);$decision=$body['decision']??null;if(!$approvalId||!in_array($decision,['approved','changes_requested'],true))Http::json(['error'=>'validation_error'],422);
    $pdo->beginTransaction();try{$find=$pdo->prepare("SELECT ar.requested_by_user_id,ar.project_id,p.name FROM approval_requests ar INNER JOIN projects p ON p.project_id=ar.project_id WHERE ar.approval_request_id=? AND ar.reviewer_user_id=? AND ar.status='pending' FOR UPDATE");$find->execute([$approvalId,currentUserId()]);$approval=$find->fetch();if(!$approval){$pdo->rollBack();Http::json(['error'=>'not_found'],404);}$pdo->prepare('UPDATE approval_requests SET status=?,decided_at=UTC_TIMESTAMP(3) WHERE approval_request_id=?')->execute([$decision,$approvalId]);$pdo->prepare("INSERT INTO notifications(user_id,project_id,notification_kind,title,body) VALUES(?,?,'approval_decided',?,?)")->execute([$approval['requested_by_user_id'],$approval['project_id'],$decision==='approved'?'Project approved':'Changes requested',$approval['name']]);$pdo->commit();Http::json(['status'=>$decision]);}catch(Throwable $e){if($pdo->inTransaction())$pdo->rollBack();throw $e;}
}
header('Allow: GET, POST, PATCH');Http::json(['error'=>'method_not_allowed'],405);
