<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';

$passed=0;$failed=0;
$check=function(bool $condition,string $name)use(&$passed,&$failed):void{if($condition){$passed++;echo "PASS $name\n";}else{$failed++;echo "FAIL $name\n";}};
$rule=function(int $id,string $category,string $scope,string $target,string $subject,string $operator,string $kind='boolean',array $constraint=[]):array{
    return ['campaign_rule_version_item_id'=>$id,'category'=>$category,'normalized_wording'=>"rule-$id",'scope_level'=>$scope,'scope_target'=>$target?:null,'governed_subject'=>$subject,'predicate_key'=>$subject,'operator_key'=>$operator,'constraint_kind'=>$kind,'constraint_payload'=>$constraint,'is_enforceable'=>true];
};
$types=fn(array $result):array=>array_column($result['conflicts'],'conflict_type');

$duplicate=$rule(1,'Mandatory','project','','brand','must');$duplicate['normalized_wording']='Use brand name';$duplicate2=$duplicate;$duplicate2['campaign_rule_version_item_id']=2;
$result=CampaignRuleConflictService::detectRules([$duplicate,$duplicate2],['platform'=>'TikTok','video_id'=>8,'clip_candidate_id'=>4]);
$check(in_array('exact_duplicate',$types($result),true)&&$result['blocking_count']===0,'exact duplicates are advisory and deterministic');

$result=CampaignRuleConflictService::detectRules([$rule(3,'Mandatory','project','','price','must'),$rule(4,'Prohibited','project','','price','must_not')],[]);
$check(in_array('mandatory_prohibited',$types($result),true)&&$result['blocking_count']===1,'mandatory versus prohibited blocks at equal scope');

$result=CampaignRuleConflictService::detectRules([$rule(5,'Mandatory','project','','music','equals','boolean',['value'=>'on']),$rule(6,'Mandatory','project','','music','equals','boolean',['value'=>'off'])],[]);
$check(in_array('mutually_exclusive',$types($result),true),'mutually exclusive values block');

$result=CampaignRuleConflictService::detectRules([$rule(7,'Mandatory','project','','duration','between','duration',['min'=>15,'max'=>20,'unit'=>'seconds']),$rule(8,'Mandatory','project','','duration','between','duration',['min'=>30,'max'=>45,'unit'=>'seconds'])],[]);
$check(in_array('duration_constraint',$types($result),true)&&$result['blocking_count']===1,'disjoint duration ranges block');

$result=CampaignRuleConflictService::detectRules([$rule(9,'Mandatory','project','','duration','between','duration',['min'=>15,'max'=>30,'unit'=>'seconds']),$rule(10,'Mandatory','project','','duration','between','duration',['min'=>20,'max'=>45,'unit'=>'seconds'])],[]);
$check($result['blocking_count']===0,'overlapping duration ranges remain compatible');

$result=CampaignRuleConflictService::detectRules([$rule(11,'Mandatory','project','','caption_words','between','numeric',['min'=>2,'max'=>4]),$rule(12,'Mandatory','project','','caption_words','between','numeric',['min'=>8,'max'=>10])],[]);
$check(in_array('numeric_constraint',$types($result),true),'disjoint numeric ranges block');

$result=CampaignRuleConflictService::detectRules([$rule(13,'Mandatory','project','','price','must'),$rule(14,'Prohibited','project','','logo','must_not')],[]);
$check(count($result['conflicts'])===0,'different governed subjects do not conflict');

$project=$rule(15,'Prohibited','project','','price','must_not');$platform=$rule(16,'Mandatory','platform','TikTok','price','must');
$result=CampaignRuleConflictService::detectRules([$project,$platform],['platform'=>'TikTok']);
$override=array_values(array_filter($result['conflicts'],fn($c)=>$c['conflict_type']==='scope_override'))[0]??null;
$check($override&&$override['resolution_state']==='policy_resolved'&&$override['winning_item_id']===16&&$result['blocking_count']===0,'D022 platform exception overrides overlapping project default');

$result=CampaignRuleConflictService::detectRules([$project,$platform],['platform'=>'YouTube Shorts']);
$check(count($result['conflicts'])===0,'platform exception does not affect another target');

$video=$rule(17,'Prohibited','video','72','price','must_not');
$result=CampaignRuleConflictService::detectRules([$platform,$video],['platform'=>'TikTok','video_id'=>72]);
$check(($result['conflicts'][0]['winning_item_id']??0)===17,'D022 video overrides matching platform rule');

$clip=$rule(18,'Mandatory','clip','501','price','must');
$result=CampaignRuleConflictService::detectRules([$video,$clip],['video_id'=>72,'clip_candidate_id'=>501]);
$check(($result['conflicts'][0]['winning_item_id']??0)===18,'D022 clip overrides matching video rule');

$sameA=$rule(19,'Mandatory','platform','TikTok','price','must');$sameB=$rule(20,'Prohibited','platform','TikTok','price','must_not');
$result=CampaignRuleConflictService::detectRules([$sameA,$sameB],['platform'=>'TikTok']);
$check($result['blocking_count']===1&&($result['conflicts'][0]['winning_item_id']??null)===null,'equal specificity never uses hidden precedence');

$result=CampaignRuleConflictService::detectRules([$rule(21,'Mandatory','project','','duration','between','duration',['min'=>5,'max'=>10,'unit'=>'seconds']),$rule(22,'Prohibited','project','','duration','must_not')],[]);
$check($result['blocking_count']===1,'category conflict blocks even with a duration rule');

$unsafe=$rule(23,'Mandatory','secret','','price','must');
try{CampaignRuleConflictService::detectRules([$unsafe],[]);$invalid=false;}catch(InvalidArgumentException){$invalid=true;}
$check($invalid,'unknown scope fails closed');

$check(CampaignRuleConflictService::POLICY_VERSION==='campaign-rule-scope-precedence.d022.v1','D022 policy version is pinned');
$check(CampaignRuleConflictService::specificity('project')<CampaignRuleConflictService::specificity('platform')&&CampaignRuleConflictService::specificity('platform')<CampaignRuleConflictService::specificity('video')&&CampaignRuleConflictService::specificity('video')<CampaignRuleConflictService::specificity('clip'),'specificity order is project platform video clip');

echo "RESULT passed=$passed failed=$failed\n";if($failed)exit(1);
