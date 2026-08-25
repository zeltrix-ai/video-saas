<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/src/bootstrap.php';
Http::requireMethod('POST'); $userId=currentUserId(); Auth::requireCsrf(); $body=Http::body();
$projectId=filter_var($body['project_id'] ?? null,FILTER_VALIDATE_INT) ?: null; $requestId=VideoContext::requestId($body['request_id'] ?? null); $videoIds=$body['video_ids'] ?? null;
if (!$projectId || !is_array($videoIds) || !$videoIds || count($videoIds)>20) Http::json(['error'=>'validation_error','field'=>'video_ids'],422);
$videoIds=array_map('intval',$videoIds); if (count(array_unique($videoIds))!==count($videoIds) || min($videoIds)<1) Http::json(['error'=>'validation_error','field'=>'video_ids'],422);
$pdo=Database::connection();
$replay=static function() use($pdo,$userId,$requestId,$projectId): ?array {
    $q=$pdo->prepare('SELECT batch_generation_request_id,project_id,status FROM batch_generation_requests WHERE requested_by_user_id=? AND request_id=?'); $q->execute([$userId,$requestId]); $row=$q->fetch();
    if (!$row) return null; if ((int)$row['project_id']!==$projectId) throw new DomainException('idempotency_conflict');
    $items=$pdo->prepare('SELECT video_id,processing_job_id,generation_run_id,sequence_no FROM batch_generation_items WHERE batch_generation_request_id=? ORDER BY sequence_no'); $items->execute([(int)$row['batch_generation_request_id']]);
    return ['batch_generation_request_id'=>(int)$row['batch_generation_request_id'],'project_id'=>$projectId,'request_id'=>$requestId,'status'=>$row['status'],'idempotent_replay'=>true,'items'=>$items->fetchAll()];
};
try {
    if ($prior=$replay()) Http::json($prior,200);
    $pdo->beginTransaction(); $project=$pdo->prepare('SELECT p.workspace_id,p.videos_revision FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL FOR UPDATE'); $project->execute([$projectId,$userId]); $projectRow=$project->fetch();
    if (!$projectRow) { $pdo->rollBack(); Http::json(['error'=>'not_found'],404); }
    $expected=filter_var($body['expected_project_revision'] ?? null,FILTER_VALIDATE_INT);
    if ($expected!==false && $expected!==null && (int)$expected!==(int)$projectRow['videos_revision']) { $pdo->rollBack(); Http::json(['error'=>'stale_project_videos','current_revision'=>(int)$projectRow['videos_revision']],409); }
    $placeholders=implode(',',array_fill(0,count($videoIds),'?')); $q=$pdo->prepare("SELECT pv.*,p.workspace_id,p.name AS project_name,ma.original_filename,ma.storage_key,ma.duration_ms FROM project_videos pv INNER JOIN projects p ON p.project_id=pv.project_id INNER JOIN media_assets ma ON ma.media_asset_id=pv.media_asset_id AND ma.deleted_at IS NULL WHERE pv.project_id=? AND pv.video_id IN ($placeholders) AND pv.archived_at IS NULL FOR UPDATE"); $q->execute(array_merge([$projectId],$videoIds));
    $byId=[]; foreach($q->fetchAll() as $video) $byId[(int)$video['video_id']]=$video;
    if (count($byId)!==count($videoIds)) { $pdo->rollBack(); Http::json(['error'=>'context_mismatch','message'=>'Every batch video must be active in the selected project.'],409); }
    $insert=$pdo->prepare('INSERT INTO batch_generation_requests(workspace_id,project_id,requested_by_user_id,request_id,project_videos_revision) VALUES(?,?,?,?,?)'); $insert->execute([(int)$projectRow['workspace_id'],$projectId,$userId,$requestId,(int)$projectRow['videos_revision']]); $batchId=(int)$pdo->lastInsertId();
    $itemInsert=$pdo->prepare('INSERT INTO batch_generation_items(batch_generation_request_id,project_id,video_id,sequence_no,processing_job_id,generation_run_id) VALUES(?,?,?,?,?,?)'); $items=[];
    foreach($videoIds as $sequence=>$videoId) { $childId='batch-child:'.substr(hash('sha256',$requestId.':'.$videoId),0,48); $child=GenerationService::create($pdo,$userId,$byId[$videoId],$childId,[]); $itemInsert->execute([$batchId,$projectId,$videoId,$sequence,(int)$child['processing_job_id'],(int)$child['generation_run_id']]); $items[]=['video_id'=>$videoId,'processing_job_id'=>(int)$child['processing_job_id'],'generation_run_id'=>(int)$child['generation_run_id'],'sequence_no'=>$sequence]; }
    $pdo->commit(); Http::json(['batch_generation_request_id'=>$batchId,'project_id'=>$projectId,'request_id'=>$requestId,'status'=>'queued','idempotent_replay'=>false,'items'=>$items],202);
} catch(DomainException $exception) { if($pdo->inTransaction()) $pdo->rollBack(); Http::json(['error'=>$exception->getMessage()],409); }
  catch(Throwable $exception) { if($pdo->inTransaction()) $pdo->rollBack(); if($exception instanceof PDOException && (string)$exception->getCode()==='23000' && ($prior=$replay())) Http::json($prior,200); throw $exception; }
