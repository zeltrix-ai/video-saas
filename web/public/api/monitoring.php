<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/src/bootstrap.php';

$pdo=Database::connection(); $userId=currentUserId(); $method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');
try {
    if($method==='GET') {
        $workspaceId=filter_var($_GET['workspace_id']??null,FILTER_VALIDATE_INT);
        if(!$workspaceId) Http::json(['error'=>'validation_error','field'=>'workspace_id'],422);
        Http::json(ReleaseService::dashboard($pdo,(int)$workspaceId,$userId));
    }
    if($method==='POST') {
        Auth::requireCsrf(); $body=Http::body();
        $workspaceId=filter_var($body['workspace_id']??null,FILTER_VALIDATE_INT); $expected=filter_var($body['expected_lock_version']??null,FILTER_VALIDATE_INT);
        $action=(string)($body['action']??''); $requestId=VideoContext::requestId($body['request_id']??null); $reason=trim((string)($body['reason']??''));
        if(!$workspaceId || !$expected) Http::json(['error'=>'validation_error'],422);
        $pdo->beginTransaction();
        $result=match($action) {
            'pause'=>ReleaseService::pause($pdo,(int)$workspaceId,$userId,(int)$expected,$requestId,$reason),
            'rollback'=>ReleaseService::rollback($pdo,(int)$workspaceId,$userId,(int)$expected,$requestId,$reason),
            'recover'=>ReleaseService::recover($pdo,(int)$workspaceId,$userId,(int)$expected,$requestId,$reason),
            'promote'=>ReleaseService::promote($pdo,(int)$workspaceId,$userId,(int)filter_var($body['release_bundle_id']??0,FILTER_VALIDATE_INT),(int)$expected,$requestId,$reason),
            default=>throw new InvalidArgumentException('release_action'),
        };
        $pdo->commit(); Http::json($result);
    }
    header('Allow: GET, POST'); Http::json(['error'=>'method_not_allowed'],405);
} catch(DomainException $exception) {
    if($pdo->inTransaction()) $pdo->rollBack(); $code=$exception->getMessage();
    Http::json(['error'=>$code],$code==='forbidden'?403:($code==='not_found'?404:409));
} catch(InvalidArgumentException $exception) {
    if($pdo->inTransaction()) $pdo->rollBack(); Http::json(['error'=>'validation_error','field'=>$exception->getMessage()],422);
} catch(Throwable $exception) { if($pdo->inTransaction()) $pdo->rollBack(); throw $exception; }
