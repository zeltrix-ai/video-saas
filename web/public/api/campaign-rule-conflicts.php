<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/src/bootstrap.php';

$pdo=Database::connection();
$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');
$userId=currentUserId();

try{
    if($method==='GET'){
        $projectId=filter_input(INPUT_GET,'project_id',FILTER_VALIDATE_INT)?:null;
        if(!$projectId)Http::json(['error'=>'validation_error','field'=>'project_id'],422);
        Http::json(CampaignRuleConflictService::listing($pdo,(int)$projectId,$userId));
    }
    if($method==='POST'){
        Auth::requireCsrf();
        $body=Http::body();
        $projectId=filter_var($body['project_id']??null,FILTER_VALIDATE_INT)?:null;
        $action=(string)($body['action']??'');
        if(!$projectId)Http::json(['error'=>'validation_error','field'=>'project_id'],422);
        if($action==='scan'){
            $versionId=filter_var($body['campaign_rule_version_id']??null,FILTER_VALIDATE_INT)?:null;
            if(!$versionId)Http::json(['error'=>'validation_error','field'=>'campaign_rule_version_id'],422);
            $context=is_array($body['target_context']??null)?$body['target_context']:[];
            Http::json(CampaignRuleConflictService::scan($pdo,(int)$projectId,(int)$versionId,$userId,$context),201);
        }
        if($action==='resolve'){
            $versionId=filter_var($body['parent_campaign_rule_version_id']??null,FILTER_VALIDATE_INT)?:null;
            $scanId=filter_var($body['campaign_rule_conflict_scan_id']??null,FILTER_VALIDATE_INT)?:null;
            $revision=filter_var($body['expected_active_revision']??null,FILTER_VALIDATE_INT,['options'=>['min_range'=>0]]);
            $expected=filter_var($body['expected_active_version_id']??null,FILTER_VALIDATE_INT)?:null;
            if(!$versionId||!$scanId||$revision===false||!is_array($body['decisions']??null))Http::json(['error'=>'validation_error'],422);
            $requestId=VideoContext::requestId($body['request_id']??null);
            $result=CampaignRuleConflictService::resolve($pdo,(int)$projectId,(int)$versionId,(int)$scanId,$userId,$requestId,$expected?(int)$expected:null,(int)$revision,$body['decisions'],(string)($body['reason']??''));
            Http::json($result,$result['idempotent_replay']?200:201);
        }
        if($action==='revalidate'){
            $versionId=filter_var($body['campaign_rule_version_id']??null,FILTER_VALIDATE_INT)?:null;
            if(!$versionId)Http::json(['error'=>'validation_error','field'=>'campaign_rule_version_id'],422);
            $requestId=VideoContext::requestId($body['request_id']??null);
            $result=CampaignRuleConflictService::revalidate($pdo,(int)$projectId,(int)$versionId,$userId,$requestId,is_array($body['target']??null)?$body['target']:[]);
            Http::json($result,$result['idempotent_replay']?200:201);
        }
        Http::json(['error'=>'validation_error','field'=>'action'],422);
    }
}catch(OutOfBoundsException){Http::json(['error'=>'not_found'],404);}
catch(DomainException|InvalidArgumentException $exception){
    $error=$exception->getMessage();
    $unprocessable=in_array($error,['invalid_scope_level','scope_target_required','invalid_constraint_payload','invalid_constraint_kind','invalid_resolution_reason','invalid_resolution_decision','duplicate_conflict_decision','unknown_resolution_field','invalid_resolution_edit','unresolved_conflicts','resolution_incomplete','revalidation_target_required'],true);
    Http::json(['error'=>$error],$unprocessable?422:409);
}

header('Allow: GET, POST');
Http::json(['error'=>'method_not_allowed'],405);
