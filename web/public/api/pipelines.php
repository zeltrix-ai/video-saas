<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/src/bootstrap.php';

$pdo=Database::connection();$userId=currentUserId();$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');
if($method==='GET'){
    $jobId=filter_input(INPUT_GET,'processing_job_id',FILTER_VALIDATE_INT);if(!$jobId)Http::json(['error'=>'validation_error','field'=>'processing_job_id'],422);
    $job=JobService::snapshot($pdo,(int)$jobId,$userId);if(!$job||$job['type_key']!=='specialist_pipeline')Http::json(['error'=>'not_found'],404);
    $run=$pdo->prepare('SELECT spr.* FROM specialist_pipeline_runs spr JOIN projects p ON p.project_id=spr.project_id JOIN workspace_members wm ON wm.workspace_id=p.workspace_id AND wm.user_id=? WHERE spr.processing_job_id=?');$run->execute([$userId,$jobId]);$pipeline=$run->fetch()?:null;$stages=[];$handoff=null;
    if($pipeline){$stage=$pdo->prepare('SELECT sequence_no,stage_key,input_schema_version,output_schema_version,component_key,component_version,model_revision,prompt_version,timeout_seconds,retry_safe,retry_policy,attempt_limit,cancellation_behavior,checkpoint_schema_version,resource_profile,cache_version,cache_key,input_hash,is_required,failure_policy,status,evidence_status,failure_code,started_at,completed_at FROM specialist_stage_runs WHERE specialist_pipeline_run_id=? ORDER BY sequence_no');$stage->execute([$pipeline['specialist_pipeline_run_id']]);$stages=$stage->fetchAll();$q=$pdo->prepare('SELECT * FROM pipeline_qa_handoffs WHERE specialist_pipeline_run_id=?');$q->execute([$pipeline['specialist_pipeline_run_id']]);$handoff=$q->fetch()?:null;}
    Http::json(['job'=>$job,'pipeline'=>$pipeline,'stages'=>$stages,'qa_handoff'=>$handoff]);
}
if($method==='POST'){
    Auth::requireCsrf();$body=Http::body();$projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT)?:null;$videoId=filter_var($body['video_id']??null,FILTER_VALIDATE_INT)?:null;
    $video=VideoContext::resolve($pdo,$userId,$projectId,$videoId);$requestId=VideoContext::requestId($body['request_id']??null);
    $pdo->beginTransaction();try{$result=GenerationService::create($pdo,$userId,$video,$requestId,$body,'specialist_pipeline');$pdo->commit();$result['context']=VideoContext::envelope($video,$userId,null,null,$requestId);Http::json($result,202);}catch(Throwable $e){if($pdo->inTransaction())$pdo->rollBack();throw$e;}
}
header('Allow: GET, POST');Http::json(['error'=>'method_not_allowed'],405);
