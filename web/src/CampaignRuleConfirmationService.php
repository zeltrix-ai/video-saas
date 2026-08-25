<?php
declare(strict_types=1);

final class CampaignRuleConfirmationService
{
    public const CONFIRMATION_SCHEMA_VERSION='campaign-rule-confirmation.v1';
    public const CONFIRMED_RULE_SCHEMA_VERSION='confirmed-campaign-rule.v1';
    public const POLICY_VERSION='campaign-rule-confirmation-policy.v1';
    public const MANAGE_ROLES=['owner','admin','editor'];
    public const CATEGORIES=['Mandatory','Preferred','Avoid','Prohibited'];
    public const SCOPES=['all_clips','opening','captions','audio','visual','platform','custom'];
    public const DECISIONS=['accepted','edited','rejected'];
    public const DISPOSITIONS=['not_applicable','unresolved','explicitly_accepted','resolved'];

    public static function isMaterial(array $proposal):bool
    {
        return (string)($proposal['uncertainty']??'clear')!=='clear'
            || (string)($proposal['evidence_kind']??'direct')==='inferred'
            || trim((string)($proposal['conflict_group']??''))!=='';
    }

    public static function normalizeReview(array $proposal,array $input,bool $allowUnresolved=false):array
    {
        $decision=(string)($input['decision']??'');
        if(!in_array($decision,self::DECISIONS,true)) throw new DomainException('invalid_review_decision');
        $material=self::isMaterial($proposal);
        $disposition=(string)($input['uncertainty_disposition']??'not_applicable');
        if(!in_array($disposition,self::DISPOSITIONS,true)) throw new DomainException('invalid_uncertainty_disposition');
        if($decision==='rejected') $disposition='not_applicable';
        elseif($material && !in_array($disposition,['explicitly_accepted','resolved'],true) && !$allowUnresolved) throw new DomainException('material_uncertainty_unresolved');
        elseif(!$material && $disposition!=='not_applicable') throw new DomainException('invalid_uncertainty_disposition');

        $category=(string)$proposal['category'];
        $wording=trim((string)$proposal['normalized_wording']);
        $scope=(string)$proposal['applicability_scope'];
        $userAuthored=false;
        if($decision==='edited'){
            $category=(string)($input['category']??'');
            $wording=trim((string)($input['normalized_wording']??''));
            $scope=(string)($input['applicability_scope']??'');
            $userAuthored=true;
        }
        if(!in_array($category,self::CATEGORIES,true)) throw new DomainException('invalid_rule_category');
        if($wording===''||mb_strlen($wording)>500) throw new DomainException('invalid_rule_wording');
        if(!in_array($scope,self::SCOPES,true)) throw new DomainException('invalid_rule_scope');
        return [
            'proposal_id'=>(int)$proposal['campaign_rule_proposal_id'],
            'decision'=>$decision,'category'=>$category,'normalized_wording'=>$wording,
            'applicability_scope'=>$scope,'uncertainty_disposition'=>$disposition,
            'material_uncertainty'=>$material,'user_authored'=>$userAuthored,
            'is_enforceable'=>$decision!=='rejected'&&$disposition!=='unresolved'
        ];
    }

    public static function confirmationPayloadHash(int $projectId,int $batchId,int $expectedVersionId,int $expectedRevision,array $decisions):string
    {
        usort($decisions,static fn(array $a,array $b)=>(int)($a['proposal_id']??0)<=>(int)($b['proposal_id']??0));
        return hash('sha256',json_encode([
            'schema'=>self::CONFIRMATION_SCHEMA_VERSION,'project_id'=>$projectId,'batch_id'=>$batchId,
            'expected_active_version_id'=>$expectedVersionId,'expected_active_revision'=>$expectedRevision,
            'decisions'=>$decisions
        ],JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE));
    }

    public static function saveReview(PDO $pdo,int $projectId,int $batchId,int $proposalId,int $userId,array $input):array
    {
        $access=GuidelineService::projectAccess($pdo,$projectId,$userId); self::requireManage($access);
        $query=$pdo->prepare(
            "SELECT rp.*,b.workspace_id,b.project_id,b.guideline_version_id,b.status AS batch_status,gv.campaign_guideline_id
             FROM campaign_rule_proposals rp
             JOIN campaign_rule_extraction_batches b ON b.campaign_rule_extraction_batch_id=rp.campaign_rule_extraction_batch_id
             JOIN guideline_versions gv ON gv.guideline_version_id=b.guideline_version_id AND gv.project_id=b.project_id
             WHERE rp.campaign_rule_proposal_id=? AND b.campaign_rule_extraction_batch_id=? AND b.project_id=? AND b.workspace_id=?"
        );
        $query->execute([$proposalId,$batchId,$projectId,(int)$access['workspace_id']]);$proposal=$query->fetch();
        if(!$proposal) throw new OutOfBoundsException('proposal_not_found');
        if((string)$proposal['batch_status']!=='succeeded') throw new DomainException('proposal_batch_not_ready');
        $normalized=self::normalizeReview($proposal,$input,true);
        $pdo->beginTransaction();
        try{
            $statement=$pdo->prepare(
                "INSERT INTO campaign_rule_review_drafts(workspace_id,project_id,campaign_guideline_id,guideline_version_id,campaign_rule_extraction_batch_id,campaign_rule_proposal_id,reviewed_by_user_id,decision,final_category,final_wording,final_applicability_scope,uncertainty_disposition,user_authored)
                 VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)
                 ON DUPLICATE KEY UPDATE campaign_rule_review_draft_id=LAST_INSERT_ID(campaign_rule_review_draft_id),decision=VALUES(decision),final_category=VALUES(final_category),final_wording=VALUES(final_wording),final_applicability_scope=VALUES(final_applicability_scope),uncertainty_disposition=VALUES(uncertainty_disposition),user_authored=VALUES(user_authored),review_revision=review_revision+1"
            );
            $statement->execute([(int)$access['workspace_id'],$projectId,(int)$proposal['campaign_guideline_id'],(int)$proposal['guideline_version_id'],$batchId,$proposalId,$userId,$normalized['decision'],$normalized['category'],$normalized['normalized_wording'],$normalized['applicability_scope'],$normalized['uncertainty_disposition'],$normalized['user_authored']?1:0]);
            $id=(int)$pdo->query('SELECT LAST_INSERT_ID()')->fetchColumn();
            if(!$id){$idQuery=$pdo->prepare('SELECT campaign_rule_review_draft_id FROM campaign_rule_review_drafts WHERE reviewed_by_user_id=? AND campaign_rule_proposal_id=?');$idQuery->execute([$userId,$proposalId]);$id=(int)$idQuery->fetchColumn();}
            $pdo->commit();
            return ['project_id'=>$projectId,'batch_id'=>$batchId,'proposal_id'=>$proposalId,'review'=>self::reviewPayload($normalized)+['campaign_rule_review_draft_id'=>$id],'rules_are_proposals'=>true,'enforceable_rule_count'=>0];
        }catch(Throwable $exception){if($pdo->inTransaction())$pdo->rollBack();throw $exception;}
    }

    public static function listing(PDO $pdo,int $projectId,int $userId,?int $batchId=null,?int $versionId=null):array
    {
        $access=GuidelineService::projectAccess($pdo,$projectId,$userId);
        $campaign=$pdo->prepare(
            'SELECT cg.campaign_guideline_id,av.campaign_rule_version_id,av.active_revision,av.activated_at,av.activated_by_user_id
             FROM campaign_guidelines cg LEFT JOIN campaign_rule_active_versions av ON av.campaign_guideline_id=cg.campaign_guideline_id
             WHERE cg.project_id=?'
        );$campaign->execute([$projectId]);$center=$campaign->fetch();
        if(!$center) return ['project_id'=>$projectId,'campaign_guideline_id'=>null,'can_manage'=>(bool)$access['can_manage'],'active_campaign_rule_version_id'=>null,'active_revision'=>0,'enforceable_rule_count'=>0,'batches'=>[],'versions'=>[]];
        $proposalData=CampaignRuleService::listing($pdo,$projectId,$userId,null,$batchId);
        foreach($proposalData['batches'] as &$batch){
            foreach($batch['proposals'] as &$proposal){
                $draft=$pdo->prepare('SELECT decision,final_category,final_wording,final_applicability_scope,uncertainty_disposition,user_authored,review_revision,updated_at FROM campaign_rule_review_drafts WHERE reviewed_by_user_id=? AND campaign_rule_proposal_id=?');
                $draft->execute([$userId,(int)$proposal['campaign_rule_proposal_id']]);$row=$draft->fetch();
                $material=self::isMaterial($proposal);$proposal['material_uncertainty']=$material;
                if($row){$row['user_authored']=(bool)$row['user_authored'];$row['review_revision']=(int)$row['review_revision'];$proposal['review']=$row;$proposal['review_state']=$row['uncertainty_disposition']==='unresolved'?'Needs clarification':ucfirst((string)$row['decision']);}
                else{$proposal['review']=null;$proposal['review_state']=$material?'Needs clarification':'Proposed';}
            }unset($proposal);
        }unset($batch);
        $params=[$projectId,(int)$center['campaign_guideline_id']];$where='v.project_id=? AND v.campaign_guideline_id=?';
        if($versionId){$where.=' AND v.campaign_rule_version_id=?';$params[]=$versionId;}
        $versions=$pdo->prepare("SELECT v.*,u.display_name AS confirmer_name FROM campaign_rule_versions v JOIN users u ON u.user_id=v.confirmed_by_user_id WHERE $where ORDER BY v.version_no DESC LIMIT 50");
        $versions->execute($params);$versionRows=[];
        foreach($versions->fetchAll() as $version){
            $items=$pdo->prepare('SELECT i.*,ga.ordinal_no AS anchor_ordinal,ga.page_number,ga.section_label,ga.char_start,ga.char_end,ga.anchor_sha256 FROM campaign_rule_version_items i JOIN guideline_text_anchors ga ON ga.guideline_text_anchor_id=i.source_guideline_text_anchor_id WHERE i.campaign_rule_version_id=? ORDER BY i.ordinal_no');
            $items->execute([(int)$version['campaign_rule_version_id']]);$version['items']=array_map([self::class,'itemPayload'],$items->fetchAll());
            $version['exact_context']=json_decode((string)$version['exact_context'],true,32,JSON_THROW_ON_ERROR);
            foreach(['campaign_rule_version_id','workspace_id','project_id','campaign_guideline_id','guideline_version_id','campaign_rule_extraction_batch_id','version_no','parent_campaign_rule_version_id','confirmed_by_user_id','release_snapshot_id','proposal_count','accepted_count','edited_count','rejected_count','enforceable_count'] as $key)if($version[$key]!==null)$version[$key]=(int)$version[$key];
            $version['is_active']=(int)$version['campaign_rule_version_id']===(int)($center['campaign_rule_version_id']??0);$versionRows[]=$version;
        }
        $activeId=$center['campaign_rule_version_id']?(int)$center['campaign_rule_version_id']:null;$activeEnforceable=0;
        if($activeId){$count=$pdo->prepare('SELECT enforceable_count FROM campaign_rule_versions WHERE campaign_rule_version_id=?');$count->execute([$activeId]);$activeEnforceable=(int)$count->fetchColumn();}
        return ['project_id'=>$projectId,'campaign_guideline_id'=>(int)$center['campaign_guideline_id'],'can_manage'=>(bool)$access['can_manage'],'active_campaign_rule_version_id'=>$activeId,'active_revision'=>(int)($center['active_revision']??0),'activated_at'=>$center['activated_at']??null,'activated_by_user_id'=>$center['activated_by_user_id']?(int)$center['activated_by_user_id']:null,'enforceable_rule_count'=>$activeEnforceable,'rules_are_proposals'=>$activeId===null,'batches'=>$proposalData['batches'],'versions'=>$versionRows];
    }

    public static function confirm(PDO $pdo,int $projectId,int $batchId,int $userId,string $requestId,?int $expectedActiveVersionId,int $expectedActiveRevision):array
    {
        $access=GuidelineService::projectAccess($pdo,$projectId,$userId);self::requireManage($access);
        $fingerprint=hash('sha256',json_encode(['schema'=>self::CONFIRMATION_SCHEMA_VERSION,'project_id'=>$projectId,'batch_id'=>$batchId,'expected_active_version_id'=>$expectedActiveVersionId,'expected_active_revision'=>$expectedActiveRevision],JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES));
        $pdo->beginTransaction();
        try{
            $prior=$pdo->prepare('SELECT campaign_rule_version_id,project_id,campaign_rule_extraction_batch_id,request_fingerprint_sha256 FROM campaign_rule_versions WHERE workspace_id=? AND confirmed_by_user_id=? AND confirmation_request_id=? FOR UPDATE');
            $prior->execute([(int)$access['workspace_id'],$userId,$requestId]);$existing=$prior->fetch();
            if($existing){
                if((int)$existing['project_id']!==$projectId||(int)$existing['campaign_rule_extraction_batch_id']!==$batchId||!hash_equals((string)$existing['request_fingerprint_sha256'],$fingerprint))throw new DomainException('idempotency_conflict');
                $pdo->commit();return self::confirmationResult($pdo,(int)$existing['campaign_rule_version_id'],true);
            }
            $batchQuery=$pdo->prepare(
                "SELECT b.*,gv.campaign_guideline_id,r.role_key FROM campaign_rule_extraction_batches b
                 JOIN guideline_versions gv ON gv.guideline_version_id=b.guideline_version_id AND gv.project_id=b.project_id
                 JOIN workspace_members wm ON wm.workspace_id=b.workspace_id AND wm.user_id=? JOIN roles r ON r.role_id=wm.role_id
                 WHERE b.campaign_rule_extraction_batch_id=? AND b.project_id=? AND b.workspace_id=? FOR UPDATE"
            );$batchQuery->execute([$userId,$batchId,$projectId,(int)$access['workspace_id']]);$batch=$batchQuery->fetch();
            if(!$batch)throw new OutOfBoundsException('proposal_batch_not_found');
            if((string)$batch['status']!=='succeeded')throw new DomainException('proposal_batch_not_ready');
            $campaignId=(int)$batch['campaign_guideline_id'];
            $pdo->prepare('INSERT IGNORE INTO campaign_rule_active_versions(campaign_guideline_id,workspace_id,project_id) VALUES(?,?,?)')->execute([$campaignId,(int)$access['workspace_id'],$projectId]);
            $activeQuery=$pdo->prepare('SELECT campaign_rule_version_id,active_revision FROM campaign_rule_active_versions WHERE campaign_guideline_id=? AND workspace_id=? AND project_id=? FOR UPDATE');
            $activeQuery->execute([$campaignId,(int)$access['workspace_id'],$projectId]);$active=$activeQuery->fetch();
            $currentId=$active['campaign_rule_version_id']?(int)$active['campaign_rule_version_id']:null;$currentRevision=(int)$active['active_revision'];
            if($currentId!==$expectedActiveVersionId||$currentRevision!==$expectedActiveRevision)throw new DomainException('stale_confirmation');
            $proposalQuery=$pdo->prepare(
                'SELECT rp.*,d.decision,d.final_category,d.final_wording,d.final_applicability_scope,d.uncertainty_disposition,d.user_authored,d.review_revision
                 FROM campaign_rule_proposals rp LEFT JOIN campaign_rule_review_drafts d ON d.campaign_rule_proposal_id=rp.campaign_rule_proposal_id AND d.reviewed_by_user_id=?
                 WHERE rp.campaign_rule_extraction_batch_id=? ORDER BY rp.ordinal_no FOR UPDATE'
            );$proposalQuery->execute([$userId,$batchId]);$proposals=$proposalQuery->fetchAll();
            if(!$proposals||(int)$batch['proposal_count']!==count($proposals))throw new DomainException('proposal_batch_incomplete');
            $decisions=[];foreach($proposals as $proposal){
                if($proposal['decision']===null)throw new DomainException(self::isMaterial($proposal)?'material_uncertainty_unresolved':'proposal_review_incomplete');
                $decisions[]=self::normalizeReview($proposal,['decision'=>$proposal['decision'],'category'=>$proposal['final_category'],'normalized_wording'=>$proposal['final_wording'],'applicability_scope'=>$proposal['final_applicability_scope'],'uncertainty_disposition'=>$proposal['uncertainty_disposition']]);
            }
            $payloadHash=self::confirmationPayloadHash($projectId,$batchId,$expectedActiveVersionId??0,$expectedActiveRevision,$decisions);
            $confirmationRelease=ReleaseService::snapshotForNewWork($pdo,(int)$access['workspace_id'],$userId,'campaign-rule-confirmation',$requestId,['project_id'=>$projectId,'guideline_version_id'=>(int)$batch['guideline_version_id']]);
            $versionQuery=$pdo->prepare('SELECT COALESCE(MAX(version_no),0)+1 FROM campaign_rule_versions WHERE campaign_guideline_id=? FOR UPDATE');$versionQuery->execute([$campaignId]);$versionNo=(int)$versionQuery->fetchColumn();
            $counts=['accepted'=>0,'edited'=>0,'rejected'=>0];foreach($decisions as $decision)$counts[$decision['decision']]++;
            $context=['schema'=>self::CONFIRMATION_SCHEMA_VERSION,'workspace_id'=>(int)$access['workspace_id'],'project_id'=>$projectId,'campaign_guideline_id'=>$campaignId,'guideline_version_id'=>(int)$batch['guideline_version_id'],'campaign_rule_extraction_batch_id'=>$batchId,'parent_campaign_rule_version_id'=>$currentId,'expected_active_revision'=>$expectedActiveRevision,'confirmed_by_user_id'=>$userId,'confirmer_role_key'=>(string)$batch['role_key'],'confirmation_request_id'=>$requestId,'confirmation_release_snapshot_id'=>(int)$confirmationRelease['release_snapshot_id'],'confirmation_release_manifest_checksum'=>(string)$confirmationRelease['manifest_checksum'],'extraction_release_snapshot_id'=>(int)$batch['release_snapshot_id'],'extraction_proposal_schema_version'=>(string)$batch['proposal_schema_version'],'extraction_prompt_version'=>(string)$batch['prompt_version'],'extraction_model_revision'=>(string)$batch['model_revision'],'extraction_policy_version'=>(string)$batch['policy_version'],'confirmed_rule_schema_version'=>self::CONFIRMED_RULE_SCHEMA_VERSION,'policy_version'=>self::POLICY_VERSION];
            $insert=$pdo->prepare(
                'INSERT INTO campaign_rule_versions(workspace_id,project_id,campaign_guideline_id,guideline_version_id,campaign_rule_extraction_batch_id,version_no,parent_campaign_rule_version_id,confirmed_by_user_id,confirmer_role_key,confirmation_request_id,request_fingerprint_sha256,confirmation_payload_sha256,extraction_proposal_schema_version,extraction_prompt_version,extraction_model_revision,extraction_policy_version,release_snapshot_id,exact_context,proposal_count,accepted_count,edited_count,rejected_count,enforceable_count) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)'
            );
            $insert->execute([(int)$access['workspace_id'],$projectId,$campaignId,(int)$batch['guideline_version_id'],$batchId,$versionNo,$currentId,$userId,(string)$batch['role_key'],$requestId,$fingerprint,$payloadHash,(string)$batch['proposal_schema_version'],(string)$batch['prompt_version'],(string)$batch['model_revision'],(string)$batch['policy_version'],(int)$confirmationRelease['release_snapshot_id'],json_encode($context,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES),count($proposals),$counts['accepted'],$counts['edited'],$counts['rejected'],$counts['accepted']+$counts['edited']]);
            $versionId=(int)$pdo->lastInsertId();
            $itemInsert=$pdo->prepare('INSERT INTO campaign_rule_version_items(campaign_rule_version_id,campaign_rule_extraction_batch_id,campaign_rule_proposal_id,source_guideline_text_anchor_id,ordinal_no,decision,category,normalized_wording,applicability_scope,scope_level,scope_target,governed_subject,constraint_kind,constraint_payload,applicability,severity,predicate_key,operator_key,confirmed_action,source_uncertainty,source_evidence_kind,uncertainty_disposition,material_uncertainty,user_authored,is_enforceable,source_supporting_quote,source_conflict_group) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
            foreach($proposals as $index=>$proposal){$decision=$decisions[$index];$metadata=self::conflictMetadata((string)$proposal['applicability'],(string)$proposal['predicate_key']);$itemInsert->execute([$versionId,$batchId,(int)$proposal['campaign_rule_proposal_id'],(int)$proposal['guideline_text_anchor_id'],(int)$proposal['ordinal_no'],$decision['decision'],$decision['category'],$decision['normalized_wording'],$decision['applicability_scope'],$metadata['scope_level'],$metadata['scope_target'],$metadata['governed_subject'],$metadata['constraint_kind'],$metadata['constraint_payload'],(string)$proposal['applicability'],(string)$proposal['severity'],(string)$proposal['predicate_key'],(string)$proposal['operator_key'],(string)$proposal['proposed_action'],(string)$proposal['uncertainty'],(string)$proposal['evidence_kind'],$decision['uncertainty_disposition'],$decision['material_uncertainty']?1:0,$decision['user_authored']?1:0,$decision['is_enforceable']?1:0,$proposal['supporting_quote'],$proposal['conflict_group']]);}
            $conflictScan=CampaignRuleConflictService::scanVersionInTransaction($pdo,$projectId,$versionId,$userId,[]);
            if((int)$conflictScan['blocking_count']>0){
                self::event($pdo,$versionId,1,'confirmed',$userId,['proposal_count'=>count($proposals),'enforceable_count'=>$counts['accepted']+$counts['edited'],'rejected_count'=>$counts['rejected'],'user_authority'=>true]);
                self::event($pdo,$versionId,2,'conflicts_detected',$userId,['campaign_rule_conflict_scan_id'=>(int)$conflictScan['campaign_rule_conflict_scan_id'],'blocking_count'=>(int)$conflictScan['blocking_count'],'policy_version'=>CampaignRuleConflictService::POLICY_VERSION]);
                $pdo->commit();
                return self::confirmationResult($pdo,$versionId,false)+['activation_blocked_by_conflicts'=>true,'conflict_scan'=>$conflictScan];
            }
            $update=$pdo->prepare('UPDATE campaign_rule_active_versions SET campaign_rule_version_id=?,active_revision=active_revision+1,activated_by_user_id=?,activated_at=UTC_TIMESTAMP(3) WHERE campaign_guideline_id=? AND active_revision=? AND campaign_rule_version_id <=> ?');
            $update->execute([$versionId,$userId,$campaignId,$expectedActiveRevision,$expectedActiveVersionId]);if($update->rowCount()!==1)throw new DomainException('stale_confirmation');
            self::event($pdo,$versionId,1,'confirmed',$userId,['proposal_count'=>count($proposals),'enforceable_count'=>$counts['accepted']+$counts['edited'],'rejected_count'=>$counts['rejected'],'user_authority'=>true]);
            self::event($pdo,$versionId,2,'activated',$userId,['active_revision'=>$expectedActiveRevision+1,'previous_campaign_rule_version_id'=>$currentId]);
            $pdo->commit();return self::confirmationResult($pdo,$versionId,false);
        }catch(Throwable $exception){
            if($pdo->inTransaction())$pdo->rollBack();
            if($exception instanceof PDOException){
                if((string)$exception->getCode()==='23000')throw new DomainException('idempotency_conflict');
                $driverCode=(int)($exception->errorInfo[1]??0);
                if((string)$exception->getCode()==='40001'||in_array($driverCode,[1205,1213],true))throw new DomainException('stale_confirmation');
            }
            throw $exception;
        }
    }

    public static function activeVersionForGeneration(PDO $pdo,int $projectId):?array
    {
        $query=$pdo->prepare(
            'SELECT v.campaign_rule_version_id,v.workspace_id,v.project_id,v.campaign_guideline_id,v.guideline_version_id,v.version_no,v.confirmation_schema_version,v.confirmed_rule_schema_version,v.policy_version,v.confirmation_payload_sha256,v.enforceable_count,av.active_revision
             FROM campaign_rule_active_versions av JOIN campaign_rule_versions v ON v.campaign_rule_version_id=av.campaign_rule_version_id AND v.workspace_id=av.workspace_id AND v.project_id=av.project_id AND v.campaign_guideline_id=av.campaign_guideline_id
             WHERE av.project_id=?'
        );$query->execute([$projectId]);$row=$query->fetch();if(!$row)return null;
        foreach(['campaign_rule_version_id','workspace_id','project_id','campaign_guideline_id','guideline_version_id','version_no','enforceable_count','active_revision'] as $key)$row[$key]=(int)$row[$key];return $row;
    }

    private static function requireManage(array $access):void
    {
        if(!in_array((string)($access['role_key']??''),self::MANAGE_ROLES,true))Http::json(['error'=>'forbidden','message'=>'Your role can review proposals but cannot confirm or activate campaign rules.'],403);
    }
    private static function reviewPayload(array $row):array{$row['material_uncertainty']=(bool)$row['material_uncertainty'];$row['user_authored']=(bool)$row['user_authored'];$row['is_enforceable']=(bool)$row['is_enforceable'];return $row;}
    private static function conflictMetadata(string $applicabilityJson,string $predicate):array
    {
        $applicability=json_decode($applicabilityJson,true,32,JSON_THROW_ON_ERROR);if(!is_array($applicability))throw new DomainException('invalid_rule_applicability');
        $scope=(string)($applicability['scope_level']??'project');if(!in_array($scope,['project','platform','video','clip'],true))throw new DomainException('invalid_rule_scope');
        $target=$applicability['scope_target']??null;if($scope!=='project'&&(!is_scalar($target)||trim((string)$target)===''))throw new DomainException('invalid_rule_scope_target');if($scope==='project')$target=null;
        $subject=trim((string)($applicability['governed_subject']??$predicate));if($subject===''||mb_strlen($subject)>80)throw new DomainException('invalid_rule_subject');
        $kind=(string)($applicability['constraint_kind']??'text');if(!in_array($kind,['text','boolean','numeric','duration'],true))throw new DomainException('invalid_rule_constraint');
        $payload=$applicability['constraint_payload']??null;if($payload!==null&&!is_array($payload))throw new DomainException('invalid_rule_constraint');
        if(in_array($kind,['numeric','duration'],true)){if(!is_array($payload)||(!array_key_exists('min',$payload)&&!array_key_exists('max',$payload)))throw new DomainException('invalid_rule_constraint');foreach(['min','max']as$key)if(array_key_exists($key,$payload)&&!is_numeric($payload[$key]))throw new DomainException('invalid_rule_constraint');if(isset($payload['min'],$payload['max'])&&(float)$payload['min']>(float)$payload['max'])throw new DomainException('invalid_rule_constraint');}
        if($kind==='boolean'&&(!is_array($payload)||!array_key_exists('value',$payload)))throw new DomainException('invalid_rule_constraint');
        return ['scope_level'=>$scope,'scope_target'=>$target===null?null:mb_substr(trim((string)$target),0,160),'governed_subject'=>$subject,'constraint_kind'=>$kind,'constraint_payload'=>$payload===null?null:json_encode($payload,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES)];
    }
    private static function itemPayload(array $row):array{foreach(['campaign_rule_version_item_id','campaign_rule_version_id','campaign_rule_extraction_batch_id','campaign_rule_proposal_id','source_guideline_text_anchor_id','ordinal_no','anchor_ordinal','page_number','char_start','char_end'] as $key)if($row[$key]!==null)$row[$key]=(int)$row[$key];foreach(['material_uncertainty','user_authored','is_enforceable'] as $key)$row[$key]=(bool)$row[$key];$row['applicability']=json_decode((string)$row['applicability'],true,32,JSON_THROW_ON_ERROR);return $row;}
    private static function event(PDO $pdo,int $versionId,int $eventNo,string $type,int $userId,array $data):void{$pdo->prepare("INSERT INTO campaign_rule_confirmation_events(campaign_rule_version_id,event_no,event_type,actor_type,actor_user_id,event_data) VALUES(?,?,?,'user',?,?)")->execute([$versionId,$eventNo,$type,$userId,json_encode($data,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES)]);}
    private static function confirmationResult(PDO $pdo,int $versionId,bool $replay):array{$query=$pdo->prepare('SELECT v.campaign_rule_version_id,v.project_id,v.campaign_guideline_id,v.guideline_version_id,v.campaign_rule_extraction_batch_id,v.version_no,v.parent_campaign_rule_version_id,v.confirmed_by_user_id,v.confirmer_role_key,v.proposal_count,v.accepted_count,v.edited_count,v.rejected_count,v.enforceable_count,v.confirmed_at,av.active_revision,av.campaign_rule_version_id AS active_campaign_rule_version_id FROM campaign_rule_versions v JOIN campaign_rule_active_versions av ON av.campaign_guideline_id=v.campaign_guideline_id AND av.workspace_id=v.workspace_id AND av.project_id=v.project_id WHERE v.campaign_rule_version_id=?');$query->execute([$versionId]);$row=$query->fetch();if(!$row)throw new RuntimeException('confirmation_result_missing');foreach(['campaign_rule_version_id','project_id','campaign_guideline_id','guideline_version_id','campaign_rule_extraction_batch_id','version_no','parent_campaign_rule_version_id','confirmed_by_user_id','proposal_count','accepted_count','edited_count','rejected_count','enforceable_count','active_revision','active_campaign_rule_version_id']as$key)if($row[$key]!==null)$row[$key]=(int)$row[$key];$isActive=(int)$row['active_campaign_rule_version_id']===(int)$row['campaign_rule_version_id'];return $row+['status'=>$isActive?'active':'confirmed','is_active'=>$isActive,'idempotent_replay'=>$replay,'rules_are_confirmed'=>true];}
}
