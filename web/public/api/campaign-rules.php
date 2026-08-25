<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/src/bootstrap.php';

$pdo=Database::connection(); $method=strtoupper($_SERVER['REQUEST_METHOD']??'GET'); $userId=currentUserId();
try {
    if($method==='GET'){
        $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT)?:null;
        $guidelineId=filter_input(INPUT_GET,'guideline_version_id',FILTER_VALIDATE_INT)?:null;
        $batchId=filter_input(INPUT_GET,'batch_id',FILTER_VALIDATE_INT)?:null;
        if(!$projectId) Http::json(['error'=>'validation_error','field'=>'project_id'],422);
        Http::json(CampaignRuleService::listing($pdo,(int)$projectId,$userId,$guidelineId?(int)$guidelineId:null,$batchId?(int)$batchId:null));
    }
    if($method==='POST'){
        Auth::requireCsrf(); $body=Http::body();
        $projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT)?:null;
        $guidelineId=filter_var($body['guideline_version_id']??null,FILTER_VALIDATE_INT)?:null;
        if(!$projectId||!$guidelineId) Http::json(['error'=>'validation_error'],422);
        $requestId=VideoContext::requestId($body['request_id']??null);
        $result=CampaignRuleService::start($pdo,(int)$projectId,(int)$guidelineId,$userId,$requestId);
        Http::json($result,$result['idempotent_replay']?200:202);
    }
} catch(OutOfBoundsException){Http::json(['error'=>'not_found'],404);}
catch(DomainException $exception){$error=$exception->getMessage();Http::json(['error'=>$error],$error==='forbidden'?403:409);}

header('Allow: GET, POST'); Http::json(['error'=>'method_not_allowed'],405);
