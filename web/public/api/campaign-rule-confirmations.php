<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/src/bootstrap.php';
$pdo=Database::connection();$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');$userId=currentUserId();
try{
    if($method==='GET'){
        $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT)?:null;$batchId=filter_input(INPUT_GET,'batch_id',FILTER_VALIDATE_INT)?:null;$versionId=filter_input(INPUT_GET,'version_id',FILTER_VALIDATE_INT)?:null;
        if(!$projectId)Http::json(['error'=>'validation_error','field'=>'project_id'],422);
        Http::json(CampaignRuleConfirmationService::listing($pdo,(int)$projectId,$userId,$batchId?(int)$batchId:null,$versionId?(int)$versionId:null));
    }
    if($method==='PATCH'){
        Auth::requireCsrf();$body=Http::body();if((string)($body['action']??'')!=='save_review')Http::json(['error'=>'validation_error','field'=>'action'],422);
        $projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT)?:null;$batchId=filter_var($body['batch_id']??null,FILTER_VALIDATE_INT)?:null;$proposalId=filter_var($body['proposal_id']??null,FILTER_VALIDATE_INT)?:null;
        if(!$projectId||!$batchId||!$proposalId)Http::json(['error'=>'validation_error'],422);
        Http::json(CampaignRuleConfirmationService::saveReview($pdo,(int)$projectId,(int)$batchId,(int)$proposalId,$userId,$body));
    }
    if($method==='POST'){
        Auth::requireCsrf();$body=Http::body();if((string)($body['action']??'')!=='confirm')Http::json(['error'=>'validation_error','field'=>'action'],422);
        $projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT)?:null;$batchId=filter_var($body['batch_id']??null,FILTER_VALIDATE_INT)?:null;$revision=filter_var($body['expected_active_revision']??null,FILTER_VALIDATE_INT,['options'=>['min_range'=>0]]);$expected=filter_var($body['expected_active_version_id']??null,FILTER_VALIDATE_INT)?:null;
        if(!$projectId||!$batchId||$revision===false)Http::json(['error'=>'validation_error'],422);
        $requestId=VideoContext::requestId($body['request_id']??null);$result=CampaignRuleConfirmationService::confirm($pdo,(int)$projectId,(int)$batchId,$userId,$requestId,$expected?(int)$expected:null,(int)$revision);
        Http::json($result,$result['idempotent_replay']?200:201);
    }
}catch(OutOfBoundsException){Http::json(['error'=>'not_found'],404);}
catch(DomainException $exception){$error=$exception->getMessage();$unprocessable=in_array($error,['invalid_review_decision','invalid_uncertainty_disposition','invalid_rule_category','invalid_rule_wording','invalid_rule_scope','invalid_rule_scope_target','invalid_rule_subject','invalid_rule_constraint','invalid_rule_applicability','material_uncertainty_unresolved','proposal_review_incomplete'],true);Http::json(['error'=>$error],$unprocessable?422:409);}
header('Allow: GET, PATCH, POST');Http::json(['error'=>'method_not_allowed'],405);
