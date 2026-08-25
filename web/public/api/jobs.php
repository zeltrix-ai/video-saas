<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$pdo=Database::connection();
$method=strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$userId=currentUserId();

if ($method === 'GET') {
    $jobId=filter_input(INPUT_GET,'id',FILTER_VALIDATE_INT);
    if (!$jobId) Http::json(['error'=>'validation_error','field'=>'id'],422);
    $job=JobService::snapshot($pdo,(int)$jobId,$userId);
    if (!$job) Http::json(['error'=>'not_found'],404);
    Http::json(['job'=>$job]);
}

if ($method === 'POST') {
    Auth::requireCsrf(); $body=Http::body();
    $jobId=filter_var($body['id'] ?? null,FILTER_VALIDATE_INT);
    $action=(string)($body['action'] ?? '');
    if (!$jobId || !in_array($action,['cancel','retry'],true)) Http::json(['error'=>'validation_error'],422);
    try {
        $job=$action === 'cancel'
            ? JobService::requestCancellation($pdo,(int)$jobId,$userId,(string)($body['reason'] ?? 'User requested cancellation'))
            : JobService::retry($pdo,(int)$jobId,$userId);
        Http::json(['job'=>$job]);
    } catch (OutOfBoundsException) {
        Http::json(['error'=>'not_found'],404);
    } catch (UnexpectedValueException) {
        Http::json(['error'=>'forbidden'],403);
    } catch (DomainException $exception) {
        Http::json(['error'=>$exception->getMessage()],409);
    }
}

header('Allow: GET, POST');
Http::json(['error'=>'method_not_allowed'],405);
