<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/CampaignRuleConfirmationService.php';

$passed=0;$failed=0;
function check(bool $condition,string $name):void{global $passed,$failed;if($condition){$passed++;echo "PASS $name\n";}else{$failed++;echo "FAIL $name\n";}}
function proposal(array $changes=[]):array{return array_merge([
    'campaign_rule_proposal_id'=>41,'campaign_rule_extraction_batch_id'=>9,
    'category'=>'Preferred','normalized_wording'=>'Keep the tone calm.',
    'applicability_scope'=>'all_clips','applicability'=>['target'=>'campaign','conditions'=>[]],
    'severity'=>'medium','uncertainty'=>'clear','evidence_kind'=>'direct',
    'predicate_key'=>'tone','operator_key'=>'prefer','proposed_action'=>'prefer'
],$changes);}
function throwsCode(callable $callback,string $code):bool{try{$callback();}catch(DomainException $e){return $e->getMessage()===$code;}return false;}

$accepted=CampaignRuleConfirmationService::normalizeReview(proposal(),['decision'=>'accepted','uncertainty_disposition'=>'not_applicable']);
check($accepted['decision']==='accepted'&&!$accepted['user_authored'],'accepted proposal remains source-authored');
$edited=CampaignRuleConfirmationService::normalizeReview(proposal(),['decision'=>'edited','category'=>'Prohibited','normalized_wording'=>'Never claim guaranteed results.','applicability_scope'=>'all_clips','uncertainty_disposition'=>'not_applicable']);
check($edited['decision']==='edited'&&$edited['user_authored']&&$edited['category']==='Prohibited','edited proposal becomes user authored');
$rejected=CampaignRuleConfirmationService::normalizeReview(proposal(),['decision'=>'rejected','uncertainty_disposition'=>'not_applicable']);
check($rejected['decision']==='rejected'&&!$rejected['is_enforceable'],'rejected proposal is never enforceable');
check(throwsCode(fn()=>CampaignRuleConfirmationService::normalizeReview(proposal(['uncertainty'=>'uncertain']),['decision'=>'accepted','uncertainty_disposition'=>'unresolved']),'material_uncertainty_unresolved'),'unresolved material uncertainty fails closed');
$explicit=CampaignRuleConfirmationService::normalizeReview(proposal(['uncertainty'=>'uncertain']),['decision'=>'accepted','uncertainty_disposition'=>'explicitly_accepted']);
check($explicit['material_uncertainty']&&$explicit['is_enforceable'],'explicit uncertainty acceptance is attributable');
check(throwsCode(fn()=>CampaignRuleConfirmationService::normalizeReview(proposal(),['decision'=>'edited','category'=>'Unknown','normalized_wording'=>'Text','uncertainty_disposition'=>'not_applicable']),'invalid_rule_category'),'unknown category rejected');
check(throwsCode(fn()=>CampaignRuleConfirmationService::normalizeReview(proposal(),['decision'=>'edited','category'=>'Mandatory','normalized_wording'=>'','uncertainty_disposition'=>'not_applicable']),'invalid_rule_wording'),'empty edited wording rejected');
check(throwsCode(fn()=>CampaignRuleConfirmationService::normalizeReview(proposal(),['decision'=>'model_confirmed','uncertainty_disposition'=>'not_applicable']),'invalid_review_decision'),'model confirmation state rejected');
$hashA=CampaignRuleConfirmationService::confirmationPayloadHash(3,9,0,0,[['proposal_id'=>2,'decision'=>'rejected'],['proposal_id'=>1,'decision'=>'accepted']]);
$hashB=CampaignRuleConfirmationService::confirmationPayloadHash(3,9,0,0,[['proposal_id'=>1,'decision'=>'accepted'],['proposal_id'=>2,'decision'=>'rejected']]);
check($hashA===$hashB&&preg_match('/^[0-9a-f]{64}$/',$hashA)===1,'confirmation hash is deterministic');
check(CampaignRuleConfirmationService::isMaterial(proposal(['uncertainty'=>'inferred','evidence_kind'=>'inferred'])),'inferred proposal is material uncertainty');
echo "RESULT passed=$passed failed=$failed\n";exit($failed?1:0);
