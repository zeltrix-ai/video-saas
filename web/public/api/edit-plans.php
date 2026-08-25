<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/src/bootstrap.php';

$pdo=Database::connection();$method=strtoupper($_SERVER['REQUEST_METHOD']??'GET');$userId=currentUserId();
try {
    if($method==='GET') {
        $planId=filter_input(INPUT_GET,'edit_plan_id',FILTER_VALIDATE_INT);if(!$planId)Http::json(['error'=>'validation_error','field'=>'edit_plan_id'],422);
        Http::json(['plan'=>EditPlanService::get($pdo,(int)$planId,$userId)]);
    }
    if($method==='POST') {
        Auth::requireCsrf();$body=Http::body();$action=(string)($body['action']??'create');
        if(!in_array($action,['create','confirm','execute'],true))Http::json(['error'=>'validation_error','field'=>'action'],422);
        $pdo->beginTransaction();
        if($action==='create') {
            $allowedBodyFields=['action','candidate_id','expected_parent_edit_version_id','request_id','idempotency_key','proposal','locks'];
            $unknown=array_values(array_diff(array_keys($body),$allowedBodyFields));
            if($unknown)Http::json(['error'=>'untrusted_context_field','field'=>$unknown[0]],422);
            $candidateId=filter_var($body['candidate_id']??null,FILTER_VALIDATE_INT);if(!$candidateId)Http::json(['error'=>'validation_error','field'=>'candidate_id'],422);
            $candidate=EditPlanService::authorizedCandidate($pdo,(int)$candidateId,$userId);if(!$candidate)Http::json(['error'=>'not_found'],404);
            $expected=filter_var($body['expected_parent_edit_version_id']??null,FILTER_VALIDATE_INT)?:null;
            $requestId=VideoContext::requestId($body['request_id']??null);$idempotency=VideoContext::requestId($body['idempotency_key']??$requestId);
            $proposal=$body['proposal']??null;if(!is_array($proposal))Http::json(['error'=>'validation_error','field'=>'proposal'],422);
            $result=EditPlanService::create($pdo,$candidate,$userId,$requestId,$idempotency,$proposal,$expected,$body['locks']??[]);$pdo->commit();Http::json(['plan'=>$result],201);
        }
        $planId=filter_var($body['edit_plan_id']??null,FILTER_VALIDATE_INT);if(!$planId)Http::json(['error'=>'validation_error','field'=>'edit_plan_id'],422);
        if($action==='confirm'){$result=EditPlanService::confirm($pdo,(int)$planId,$userId);$pdo->commit();Http::json(['plan'=>$result]);}
        $key=VideoContext::requestId($body['execution_idempotency_key']??null);$result=EditPlanService::execute($pdo,(int)$planId,$userId,$key);$pdo->commit();Http::json($result,202);
    }
    header('Allow: GET, POST');Http::json(['error'=>'method_not_allowed'],405);
} catch(EditPlanConflict $e){if($pdo->inTransaction())$pdo->rollBack();Http::json(['error'=>$e->errorCode,'message'=>$e->getMessage()],409);}
catch(InvalidArgumentException $e){if($pdo->inTransaction())$pdo->rollBack();Http::json(['error'=>'validation_error','message'=>$e->getMessage()],422);}
catch(OutOfBoundsException $e){if($pdo->inTransaction())$pdo->rollBack();Http::json(['error'=>'not_found'],404);}
catch(Throwable $e){if($pdo->inTransaction())$pdo->rollBack();throw $e;}
