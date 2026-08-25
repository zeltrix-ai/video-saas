<?php
declare(strict_types=1);
require_once dirname(__DIR__,2) . '/src/bootstrap.php';

const FILE_MAX_BYTES = 10485760;
const PASTE_MAX_BYTES = 524288;
const ALLOWED_FILE_TYPES = ['pdf','docx','txt','md'];
const GUIDELINE_MANAGE_ROLES = ['owner','admin','editor'];

$pdo=Database::connection();
$method=strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$userId=currentUserId();

if($method==='GET') {
    $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT) ?: null;
    if(!$projectId) Http::json(['error'=>'validation_error','field'=>'project_id'],422);
    $access=GuidelineService::projectAccess($pdo,(int)$projectId,$userId);
    $downloadId=filter_input(INPUT_GET,'download',FILTER_VALIDATE_INT) ?: null;
    if($downloadId) {
        $statement=$pdo->prepare(
            "SELECT gv.original_filename,ma.storage_key,ma.mime_type,ma.byte_size
             FROM guideline_versions gv
             INNER JOIN media_assets ma ON ma.media_asset_id=gv.original_media_asset_id AND ma.workspace_id=? AND ma.deleted_at IS NULL
             WHERE gv.guideline_version_id=? AND gv.project_id=? AND gv.source_kind='file'"
        );
        $statement->execute([$access['workspace_id'],$downloadId,$projectId]);
        $asset=$statement->fetch();
        if(!$asset) Http::json(['error'=>'not_found'],404);
        $path=Storage::path((string)$asset['storage_key']);
        if(!is_file($path) || filesize($path)!==(int)$asset['byte_size']) Http::json(['error'=>'source_unavailable'],410);
        header('Content-Type: '.(string)$asset['mime_type']);
        header('Content-Length: '.(string)$asset['byte_size']);
        header("Content-Disposition: attachment; filename*=UTF-8''".rawurlencode((string)$asset['original_filename']));
        header('X-Content-Type-Options: nosniff');
        readfile($path);
        exit;
    }
    $statement=$pdo->prepare(
        'SELECT cg.campaign_guideline_id,cg.current_guideline_version_id,gv.guideline_version_id,gv.project_id,gv.version_no,
                gv.source_kind,gv.original_media_asset_id,gv.original_filename,gv.document_type,gv.mime_type,gv.byte_size,
                gv.source_sha256,gv.extracted_text,gv.extracted_sha256,gv.parser_version,gv.content_trust,gv.status,
                gv.uploaded_by_user_id,u.display_name AS uploader_name,gv.uploaded_at,gv.processing_started_at,
                gv.processing_completed_at,gv.selected_by_user_id,gv.selected_at,gv.error_code,gv.error_message,
                (SELECT pj.processing_job_id FROM processing_jobs pj WHERE pj.guideline_version_id=gv.guideline_version_id ORDER BY pj.processing_job_id DESC LIMIT 1) AS processing_job_id
         FROM campaign_guidelines cg
         LEFT JOIN guideline_versions gv ON gv.campaign_guideline_id=cg.campaign_guideline_id
         LEFT JOIN users u ON u.user_id=gv.uploaded_by_user_id
         WHERE cg.project_id=? ORDER BY gv.version_no DESC'
    );
    $statement->execute([$projectId]);
    $rows=$statement->fetchAll();
    $versions=[]; $currentId=null;
    foreach($rows as $row) {
        $currentId=$row['current_guideline_version_id']!==null ? (int)$row['current_guideline_version_id'] : $currentId;
        if($row['guideline_version_id']!==null) $versions[]=GuidelineService::versionPayload($row);
    }
    Http::json(['project_id'=>(int)$projectId,'current_guideline_version_id'=>$currentId,'can_manage'=>(bool)$access['can_manage'],'role'=>$access['role_key'],'limits'=>['file_max_bytes'=>FILE_MAX_BYTES,'paste_max_bytes'=>PASTE_MAX_BYTES,'file_types'=>ALLOWED_FILE_TYPES],'versions'=>$versions]);
}

if($method==='POST') {
    Auth::requireCsrf();
    $isFile=isset($_FILES['guideline']) && is_array($_FILES['guideline']);
    $body=$isFile ? $_POST : Http::body();
    $projectId=filter_var($body['project_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
    if(!$projectId) Http::json(['error'=>'validation_error','field'=>'project_id'],422);
    $access=GuidelineService::projectAccess($pdo,(int)$projectId,$userId);
    if(!in_array($access['role_key'],GUIDELINE_MANAGE_ROLES,true)) Http::json(['error'=>'forbidden','message'=>'Your project role can view guidelines but cannot change them.'],403); // workspace_members authorization is exact.
    $requestId=VideoContext::requestId($body['request_id'] ?? null);
    $sourceKind=$isFile ? 'file' : 'pasted_text';
    $documentType='pasted_text'; $mime='text/plain; charset=utf-8'; $filename='Pasted guideline'; $size=0; $sourceHash=''; $pastedText=null; $temporaryPath=null;

    if($isFile) {
        $upload=$_FILES['guideline'];
        if(($upload['error'] ?? UPLOAD_ERR_NO_FILE)!==UPLOAD_ERR_OK) Http::json(['error'=>'upload_failed','code'=>(int)($upload['error'] ?? UPLOAD_ERR_NO_FILE)],422);
        $size=(int)($upload['size'] ?? 0);
        if($size<=0) Http::json(['error'=>'empty_file','message'=>'Guideline files cannot be empty.'],422);
        if($size>FILE_MAX_BYTES) Http::json(['error'=>'file_too_large','limit_bytes'=>FILE_MAX_BYTES],413);
        $temporaryPath=(string)($upload['tmp_name'] ?? '');
        if(!is_uploaded_file($temporaryPath) && PHP_SAPI!=='cli-server') Http::json(['error'=>'invalid_upload'],422);
        $filename=mb_substr(preg_replace('/[\x00-\x1F\x7F]/u','',basename((string)($upload['name'] ?? 'guideline'))) ?: 'guideline',0,255);
        $documentType=strtolower(pathinfo($filename,PATHINFO_EXTENSION));
        if(!in_array($documentType,ALLOWED_FILE_TYPES,true)) Http::json(['error'=>'unsupported_file_type','allowed'=>ALLOWED_FILE_TYPES],415);
        $finfo=new finfo(FILEINFO_MIME_TYPE); $detected=$finfo->file($temporaryPath) ?: 'application/octet-stream';
        $prefix=(string)file_get_contents($temporaryPath,false,null,0,8);
        $mimeAllowed=match($documentType) {
            'pdf'=>$detected==='application/pdf' && str_starts_with($prefix,'%PDF-'),
            'docx'=>in_array($detected,['application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/zip','application/octet-stream'],true) && str_starts_with($prefix,'PK'),
            'txt','md'=>in_array($detected,['text/plain','text/markdown','application/octet-stream'],true),
            default=>false,
        };
        if(!$mimeAllowed) Http::json(['error'=>'file_type_mismatch','detected_type'=>$detected],415);
        if(in_array($documentType,['txt','md'],true)) {
            $plain=(string)file_get_contents($temporaryPath);
            if(str_contains($plain,"\0") || !mb_check_encoding($plain,'UTF-8')) Http::json(['error'=>'unreadable_text'],422);
            if(trim($plain)==='') Http::json(['error'=>'empty_document'],422);
        }
        $mime=match($documentType) {'pdf'=>'application/pdf','docx'=>'application/vnd.openxmlformats-officedocument.wordprocessingml.document','md'=>'text/markdown; charset=utf-8',default=>'text/plain; charset=utf-8'};
        $sourceHash=(string)hash_file('sha256',$temporaryPath);
    } else {
        $pastedText=(string)($body['text'] ?? '');
        $size=strlen($pastedText);
        if($size===0 || trim($pastedText)==='') Http::json(['error'=>'empty_document'],422);
        if($size>PASTE_MAX_BYTES) Http::json(['error'=>'pasted_text_too_large','limit_bytes'=>PASTE_MAX_BYTES],413);
        if(str_contains($pastedText,"\0") || !mb_check_encoding($pastedText,'UTF-8')) Http::json(['error'=>'unreadable_text'],422);
        $sourceHash=hash('sha256',$pastedText);
    }

    $prior=GuidelineService::findRequest($pdo,$userId,$requestId);
    if($prior) respondToPriorGuidelineRequest($prior,(int)$projectId,$access['workspace_id'],$sourceKind,$sourceHash,$requestId);

    $storageKey=null; $destination=null;
    $pdo->beginTransaction();
    try {
        $insertRequest=$pdo->prepare('INSERT INTO guideline_ingest_requests(requested_by_user_id,workspace_id,project_id,request_id,source_kind,source_sha256) VALUES(?,?,?,?,?,?)');
        $insertRequest->execute([$userId,$access['workspace_id'],$projectId,$requestId,$sourceKind,$sourceHash]);
        $ingestId=(int)$pdo->lastInsertId();
        $lock=$pdo->prepare('SELECT project_id FROM projects WHERE project_id=? AND workspace_id=? AND archived_at IS NULL FOR UPDATE');
        $lock->execute([$projectId,$access['workspace_id']]);
        if(!$lock->fetchColumn()) throw new DomainException('project_unavailable');
        $center=$pdo->prepare('SELECT campaign_guideline_id FROM campaign_guidelines WHERE project_id=? FOR UPDATE');
        $center->execute([$projectId]); $centerId=$center->fetchColumn();
        if(!$centerId) {
            $pdo->prepare('INSERT INTO campaign_guidelines(project_id) VALUES(?)')->execute([$projectId]);
            $centerId=(int)$pdo->lastInsertId();
        } else $centerId=(int)$centerId;
        $assetId=null;
        if($isFile) {
            $storageKey='guidelines/workspace-'.$access['workspace_id'].'/project-'.$projectId.'/'.bin2hex(random_bytes(20)).'.'.$documentType;
            Storage::ensureDirectory(dirname($storageKey)); $destination=Storage::path($storageKey);
            if(!move_uploaded_file((string)$temporaryPath,$destination)) throw new RuntimeException('Unable to store uploaded guideline.');
            if(filesize($destination)!==$size || hash_file('sha256',$destination)!==$sourceHash) throw new RuntimeException('Stored guideline checksum verification failed.');
            $kindId=(int)$pdo->query("SELECT asset_kind_id FROM asset_kinds WHERE kind_key='guideline_document'")->fetchColumn();
            $asset=$pdo->prepare('INSERT INTO media_assets(workspace_id,asset_kind_id,uploaded_by_user_id,original_filename,storage_key,mime_type,byte_size,sha256) VALUES(?,?,?,?,?,?,?,?)');
            $asset->execute([$access['workspace_id'],$kindId,$userId,$filename,$storageKey,$mime,$size,$sourceHash]); $assetId=(int)$pdo->lastInsertId();
            $roleId=(int)$pdo->query("SELECT asset_role_id FROM asset_roles WHERE role_key='guideline_source'")->fetchColumn();
            $pdo->prepare('INSERT INTO project_assets(project_id,media_asset_id,asset_role_id,sort_order) VALUES(?,?,?,0)')->execute([$projectId,$assetId,$roleId]);
        }
        $number=$pdo->prepare('SELECT COALESCE(MAX(version_no),0)+1 FROM guideline_versions WHERE campaign_guideline_id=?'); $number->execute([$centerId]); $versionNo=(int)$number->fetchColumn();
        $version=$pdo->prepare('INSERT INTO guideline_versions(campaign_guideline_id,project_id,version_no,source_kind,original_media_asset_id,original_filename,document_type,mime_type,byte_size,source_sha256,pasted_source_text,uploaded_by_user_id) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)');
        $version->execute([$centerId,$projectId,$versionNo,$sourceKind,$assetId,$filename,$documentType,$mime,$size,$sourceHash,$pastedText,$userId]); $versionId=(int)$pdo->lastInsertId();
        $typeId=(int)$pdo->query("SELECT job_type_id FROM job_types WHERE type_key='guideline_extract'")->fetchColumn();
        $queuedId=(int)$pdo->query("SELECT job_status_id FROM job_statuses WHERE status_key='queued'")->fetchColumn();
        $context=['schema'=>'guideline-context.v1','workspace_id'=>(int)$access['workspace_id'],'project_id'=>(int)$projectId,'guideline_version_id'=>$versionId,'requested_by_user_id'=>$userId,'parser_version'=>'guideline-parser.v1'];
        $job=$pdo->prepare("INSERT INTO processing_jobs(project_id,guideline_version_id,job_type_id,job_status_id,requested_by_user_id,request_id,context_schema_version,input_config,stage_key,priority,max_attempts) VALUES(?,?,?,?,?,?,'guideline-context.v1',?,'queued',100,3)");
        $job->execute([$projectId,$versionId,$typeId,$queuedId,$userId,$requestId,json_encode($context,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES)]); $jobId=(int)$pdo->lastInsertId();
        JobService::recordSubmission($pdo,$jobId,$userId,'guideline_extract');
        $pdo->prepare("UPDATE guideline_ingest_requests SET original_media_asset_id=?,guideline_version_id=?,processing_job_id=?,status='completed' WHERE guideline_ingest_request_id=?")->execute([$assetId,$versionId,$jobId,$ingestId]);
        $pdo->commit();
        Http::json(['project_id'=>(int)$projectId,'workspace_id'=>(int)$access['workspace_id'],'guideline_version_id'=>$versionId,'version_no'=>$versionNo,'processing_job_id'=>$jobId,'status'=>'queued','request_id'=>$requestId,'idempotent_replay'=>false],202);
    } catch(PDOException $exception) {
        if($pdo->inTransaction()) $pdo->rollBack();
        if($destination && is_file($destination)) @unlink($destination);
        if((string)$exception->getCode()==='23000') {
            $prior=GuidelineService::findRequest($pdo,$userId,$requestId);
            if($prior) respondToPriorGuidelineRequest($prior,(int)$projectId,$access['workspace_id'],$sourceKind,$sourceHash,$requestId);
        }
        throw $exception;
    } catch(Throwable $exception) {
        if($pdo->inTransaction()) $pdo->rollBack();
        if($destination && is_file($destination)) @unlink($destination);
        throw $exception;
    }
}

if($method==='PATCH') {
    Auth::requireCsrf(); $body=Http::body();
    if(($body['action'] ?? '')!=='select_current') Http::json(['error'=>'validation_error','field'=>'action'],422);
    $projectId=filter_var($body['project_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
    $versionId=filter_var($body['guideline_version_id'] ?? null,FILTER_VALIDATE_INT) ?: null;
    if(!$projectId || !$versionId) Http::json(['error'=>'validation_error'],422);
    $access=GuidelineService::projectAccess($pdo,(int)$projectId,$userId);
    if(!in_array($access['role_key'],GUIDELINE_MANAGE_ROLES,true)) Http::json(['error'=>'forbidden','message'=>'Your project role can view guidelines but cannot change them.'],403);
    $pdo->beginTransaction();
    try {
        $center=$pdo->prepare('SELECT campaign_guideline_id FROM campaign_guidelines WHERE project_id=? FOR UPDATE');
        $center->execute([$projectId]); $centerId=$center->fetchColumn();
        if(!$centerId) { $pdo->rollBack(); Http::json(['error'=>'not_found'],404); }
        $target=$pdo->prepare("SELECT gv.guideline_version_id,gv.campaign_guideline_id,gv.status,(gv.status NOT IN ('draft','current')) AS blocked FROM guideline_versions gv WHERE gv.guideline_version_id=? AND gv.project_id=? AND gv.campaign_guideline_id=? FOR UPDATE");
        $target->execute([$versionId,$projectId,(int)$centerId]); $row=$target->fetch();
        if(!$row) { $pdo->rollBack(); Http::json(['error'=>'not_found'],404); }
        if((bool)$row['blocked']) { $pdo->rollBack(); Http::json(['error'=>'guideline_not_selectable','status'=>$row['status']],409); }
        $pdo->prepare("UPDATE guideline_versions SET status='draft',selected_by_user_id=NULL,selected_at=NULL WHERE campaign_guideline_id=? AND status='current' AND guideline_version_id<>?")->execute([(int)$row['campaign_guideline_id'],$versionId]);
        $pdo->prepare("UPDATE guideline_versions SET status='current',selected_by_user_id=?,selected_at=COALESCE(selected_at,UTC_TIMESTAMP(3)) WHERE guideline_version_id=? AND project_id=?")->execute([$userId,$versionId,$projectId]);
        $pdo->prepare('UPDATE campaign_guidelines SET current_guideline_version_id=? WHERE campaign_guideline_id=? AND project_id=?')->execute([$versionId,(int)$row['campaign_guideline_id'],$projectId]);
        $pdo->commit();
        Http::json(['project_id'=>(int)$projectId,'current_guideline_version_id'=>(int)$versionId,'status'=>'current','source_selected'=>true,'ai_rules_confirmed'=>false]);
    } catch(Throwable $exception) { if($pdo->inTransaction()) $pdo->rollBack(); throw $exception; }
}

header('Allow: GET, POST, PATCH'); Http::json(['error'=>'method_not_allowed'],405);

function respondToPriorGuidelineRequest(array $prior,int $projectId,int $workspaceId,string $sourceKind,string $sourceHash,string $requestId): never
{
    if((int)$prior['project_id']!==$projectId || (int)$prior['workspace_id']!==$workspaceId || $prior['source_kind']!==$sourceKind || !hash_equals((string)$prior['source_sha256'],$sourceHash)) Http::json(['error'=>'idempotency_conflict'],409);
    Http::json(['project_id'=>$projectId,'workspace_id'=>$workspaceId,'guideline_version_id'=>$prior['guideline_version_id']!==null?(int)$prior['guideline_version_id']:null,'processing_job_id'=>$prior['processing_job_id']!==null?(int)$prior['processing_job_id']:null,'status'=>$prior['version_status'] ?? $prior['status'],'request_id'=>$requestId,'idempotent_replay'=>true],200);
}
