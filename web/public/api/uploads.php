<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/src/bootstrap.php';

Http::requireMethod('POST');
$userId=currentUserId(); Auth::requireCsrf(); $pdo=Database::connection();
$workspaceId=filter_var($_POST['workspace_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
$requestedProjectId=filter_var($_POST['project_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
$requestId=VideoContext::requestId($_POST['request_id'] ?? null);
if ($requestedProjectId) {
    $access=$pdo->prepare('SELECT p.workspace_id FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL'); $access->execute([$requestedProjectId,$userId]);
    $authorizedWorkspace=$access->fetchColumn(); if(!$authorizedWorkspace) Http::json(['error'=>'forbidden'],403); $workspaceId=(int)$authorizedWorkspace;
} else {
    if(!$workspaceId) Http::json(['error'=>'validation_error','field'=>'workspace_id'],422);
    $access=$pdo->prepare('SELECT 1 FROM workspace_members WHERE workspace_id=? AND user_id=?'); $access->execute([$workspaceId,$userId]); if(!$access->fetchColumn()) Http::json(['error'=>'forbidden'],403);
}

$existing=$pdo->prepare('SELECT ur.*,ma.duration_ms FROM upload_requests ur LEFT JOIN media_assets ma ON ma.media_asset_id=ur.media_asset_id WHERE ur.requested_by_user_id=? AND ur.request_id=?'); $existing->execute([$userId,$requestId]); $prior=$existing->fetch();
if ($prior) {
    if ((int)($prior['requested_project_id'] ?? 0)!==(int)($requestedProjectId ?? 0) || (int)$prior['workspace_id']!==(int)$workspaceId) Http::json(['error'=>'idempotency_conflict'],409);
    if ($prior['status']==='completed') Http::json(['project_id'=>(int)$prior['project_id'],'video_id'=>(int)$prior['video_id'],'media_asset_id'=>(int)$prior['media_asset_id'],'duration_ms'=>(int)$prior['duration_ms'],'requested_clip_count'=>3,'clip_count_mode'=>'fixed','status'=>'uploaded','request_id'=>$requestId,'idempotent_replay'=>true],200);
    if ($prior['status']==='processing') Http::json(['error'=>'request_in_progress','request_id'=>$requestId],409);
    $pdo->prepare("UPDATE upload_requests SET status='processing',error_code=NULL WHERE upload_request_id=? AND status='failed'")->execute([(int)$prior['upload_request_id']]);
    $uploadRequestId=(int)$prior['upload_request_id'];
} else {
    try {
        $insert=$pdo->prepare('INSERT INTO upload_requests(requested_by_user_id,workspace_id,request_id,requested_project_id) VALUES(?,?,?,?)'); $insert->execute([$userId,$workspaceId,$requestId,$requestedProjectId]); $uploadRequestId=(int)$pdo->lastInsertId();
    } catch(PDOException $exception) {
        if((string)$exception->getCode()==='23000') Http::json(['error'=>'request_in_progress','request_id'=>$requestId],409); throw $exception;
    }
}
$fail=static function(string $code,array $payload,int $status=422) use($pdo,$uploadRequestId): never { $pdo->prepare("UPDATE upload_requests SET status='failed',error_code=? WHERE upload_request_id=?")->execute([$code,$uploadRequestId]); Http::json($payload,$status); };
if(!isset($_FILES['video']) || !is_array($_FILES['video'])) $fail('missing_video',['error'=>'validation_error','field'=>'video','message'=>'Choose a video file.']);
$upload=$_FILES['video']; if(($upload['error'] ?? UPLOAD_ERR_NO_FILE)!==UPLOAD_ERR_OK) $fail('upload_failed',['error'=>'upload_failed','code'=>(int)($upload['error'] ?? UPLOAD_ERR_NO_FILE)]);
$size=(int)($upload['size'] ?? 0); if($size<=0 || $size>1024*1024*1024) $fail('invalid_size',['error'=>'validation_error','field'=>'video','message'=>'Video must be between 1 byte and 1 GB.']);
$temporaryPath=(string)$upload['tmp_name']; $finfo=new finfo(FILEINFO_MIME_TYPE); $mime=$finfo->file($temporaryPath) ?: 'application/octet-stream';
if(!in_array($mime,['video/mp4','video/quicktime','video/webm','application/octet-stream'],true)) $fail('unsupported_media',['error'=>'invalid_video','message'=>'This file is not a supported MP4, MOV, or WEBM video. Choose another file.']);
$extension=strtolower(pathinfo((string)$upload['name'],PATHINFO_EXTENSION)); if(!in_array($extension,['mp4','mov','webm','m4v'],true)) $extension='mp4';
$storageKey='uploads/'.gmdate('Y/m').'/'.bin2hex(random_bytes(20)).'.'.$extension; Storage::ensureDirectory(dirname($storageKey)); $destination=Storage::path($storageKey);
if(!move_uploaded_file($temporaryPath,$destination)) $fail('storage_failed',['error'=>'upload_failed','message'=>'The server could not save the uploaded file.'],500);
try { $probe=MediaProbe::inspect($destination); }
catch(Throwable $exception) { @unlink($destination); $fail('invalid_video',['error'=>'invalid_video','message'=>'The file could not be decoded as a video. Choose a valid MP4, MOV, or WEBM file.']); }

$projectName=mb_substr(trim((string)($_POST['project_name'] ?? pathinfo((string)$upload['name'],PATHINFO_FILENAME))) ?: 'Untitled project',0,160);
$videoName=mb_substr(trim((string)($_POST['video_name'] ?? pathinfo((string)$upload['name'],PATHINFO_FILENAME))) ?: 'Untitled video',0,160);
$objective=mb_substr(trim((string)($_POST['objective'] ?? 'Grow reach')),0,120); $platform=mb_substr(trim((string)($_POST['target_platform'] ?? 'All platforms')),0,40);
$pdo->beginTransaction();
try {
    if($requestedProjectId) {
        $lock=$pdo->prepare('SELECT project_id FROM projects WHERE project_id=? AND archived_at IS NULL FOR UPDATE'); $lock->execute([$requestedProjectId]); if(!$lock->fetchColumn()) throw new DomainException('project_unavailable'); $projectId=(int)$requestedProjectId;
    } else {
        $statusId=(int)$pdo->query("SELECT project_status_id FROM project_statuses WHERE status_key='draft'")->fetchColumn();
        $project=$pdo->prepare('INSERT INTO projects(workspace_id,project_status_id,created_by_user_id,name,objective,target_platform) VALUES(?,?,?,?,?,?)'); $project->execute([$workspaceId,$statusId,$userId,$projectName,$objective ?: null,$platform ?: null]); $projectId=(int)$pdo->lastInsertId();
        $pdo->prepare('INSERT INTO project_defaults(project_id,target_platform,objective,updated_by_user_id) VALUES(?,?,?,?)')->execute([$projectId,$platform ?: 'All platforms',$objective ?: 'Grow reach',$userId]);
    }
    $kindId=(int)$pdo->query("SELECT asset_kind_id FROM asset_kinds WHERE kind_key='source_video'")->fetchColumn();
    $asset=$pdo->prepare('INSERT INTO media_assets(workspace_id,asset_kind_id,uploaded_by_user_id,original_filename,storage_key,mime_type,byte_size,sha256,duration_ms,width_px,height_px) VALUES(?,?,?,?,?,?,?,?,?,?,?)'); $asset->execute([$workspaceId,$kindId,$userId,mb_substr((string)$upload['name'],0,255),$storageKey,$mime,filesize($destination),hash_file('sha256',$destination),$probe['duration_ms'],$probe['width_px'],$probe['height_px']]); $assetId=(int)$pdo->lastInsertId();
    $roleId=(int)$pdo->query("SELECT asset_role_id FROM asset_roles WHERE role_key='primary_source'")->fetchColumn();
    $sort=$pdo->prepare('SELECT COALESCE(MAX(sort_order),-1)+1 FROM project_videos WHERE project_id=? FOR UPDATE'); $sort->execute([$projectId]); $sortOrder=(int)$sort->fetchColumn();
    $pdo->prepare('INSERT INTO project_assets(project_id,media_asset_id,asset_role_id,sort_order) VALUES(?,?,?,?)')->execute([$projectId,$assetId,$roleId,$sortOrder]);
    $pdo->prepare("INSERT INTO project_videos(project_id,media_asset_id,name,sort_order,clip_count_mode,requested_clip_count,status) VALUES(?,?,?,?,'fixed',3,'uploaded')")->execute([$projectId,$assetId,$videoName,$sortOrder]); $videoId=(int)$pdo->lastInsertId();
    $streamInsert=$pdo->prepare('INSERT INTO media_streams(media_asset_id,stream_index,stream_type,codec_name,sample_rate_hz,channel_count) VALUES(?,?,?,?,?,?)');
    foreach($probe['streams'] as $stream) { $type=$stream['codec_type'] ?? null; if(!in_array($type,['video','audio','subtitle'],true)) continue; $streamInsert->execute([$assetId,(int)($stream['index'] ?? 0),$type,$stream['codec_name'] ?? null,isset($stream['sample_rate'])?(int)$stream['sample_rate']:null,isset($stream['channels'])?(int)$stream['channels']:null]); }
    $pdo->prepare('UPDATE projects SET videos_revision=videos_revision+1 WHERE project_id=?')->execute([$projectId]);
    $pdo->prepare("UPDATE upload_requests SET project_id=?,video_id=?,media_asset_id=?,status='completed',error_code=NULL WHERE upload_request_id=?")->execute([$projectId,$videoId,$assetId,$uploadRequestId]);
    $pdo->commit(); Http::json(['project_id'=>$projectId,'video_id'=>$videoId,'media_asset_id'=>$assetId,'duration_ms'=>$probe['duration_ms'],'requested_clip_count'=>3,'clip_count_mode'=>'fixed','status'=>'uploaded','request_id'=>$requestId,'idempotent_replay'=>false],201);
} catch(Throwable $exception) {
    if($pdo->inTransaction()) $pdo->rollBack(); @unlink($destination); $pdo->prepare("UPDATE upload_requests SET status='failed',error_code=? WHERE upload_request_id=?")->execute(['persistence_failed',$uploadRequestId]);
    if($exception instanceof DomainException) Http::json(['error'=>'project_unavailable'],409); throw $exception;
}
