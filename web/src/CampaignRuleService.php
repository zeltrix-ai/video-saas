<?php
declare(strict_types=1);

final class CampaignRuleService
{
    public const PROMPT_VERSION='campaign-rule-extraction.v1';
    public const PROPOSAL_SCHEMA_VERSION='campaign-rule-proposal.v1';
    public const BATCH_SCHEMA_VERSION='campaign-rule-batch.v1';
    public const POLICY_VERSION='campaign-rule-policy.v2';
    public const CONTEXT_SCHEMA_VERSION='campaign-rule-context.v1';
    public const MODEL_PROVIDER='ollama-local';
    public const MODEL_NAME='qwen3-vl:2b-instruct';
    public const MODEL_REVISION='ea422f1e73652a95479954d8572d3c8c6022f628ce2d38a1a04aae1b7f2d5300';

    public static function start(PDO $pdo,int $projectId,int $guidelineVersionId,int $userId,string $requestId):array
    {
        $access=GuidelineService::projectAccess($pdo,$projectId,$userId);
        GuidelineService::requireManage($access);
        $prior=self::findByRequest($pdo,(int)$access['workspace_id'],$userId,$requestId);
        if($prior) return self::priorOrConflict($prior,$projectId,$guidelineVersionId,$requestId);

        $pdo->beginTransaction();
        try {
            $source=$pdo->prepare(
                "SELECT gv.guideline_version_id,gv.project_id,gv.campaign_guideline_id,gv.status,gv.extracted_text,gv.extracted_sha256,gv.parser_version
                 FROM guideline_versions gv
                 JOIN campaign_guidelines cg ON cg.campaign_guideline_id=gv.campaign_guideline_id AND cg.project_id=gv.project_id
                 WHERE gv.guideline_version_id=? AND gv.project_id=? AND gv.status IN ('draft','current') FOR UPDATE"
            );
            $source->execute([$guidelineVersionId,$projectId]); $guideline=$source->fetch();
            if(!$guideline) throw new OutOfBoundsException('guideline_not_found');
            if(!is_string($guideline['extracted_text']) || trim($guideline['extracted_text'])==='' || !preg_match('/^[0-9a-f]{64}$/',(string)$guideline['extracted_sha256'])) throw new DomainException('guideline_not_readable');

            $recheck=self::findByRequest($pdo,(int)$access['workspace_id'],$userId,$requestId);
            if($recheck) { $pdo->commit(); return self::priorOrConflict($recheck,$projectId,$guidelineVersionId,$requestId); }

            $snapshot=ReleaseService::snapshotForNewWork(
                $pdo,(int)$access['workspace_id'],$userId,'campaign-rule-extraction',$requestId,
                ['project_id'=>$projectId,'guideline_version_id'=>$guidelineVersionId]
            );
            $type=$pdo->query("SELECT job_type_id FROM job_types WHERE type_key='campaign_rule_extract'")->fetchColumn();
            $queued=$pdo->query("SELECT job_status_id FROM job_statuses WHERE status_key='queued'")->fetchColumn();
            if(!$type || !$queued) throw new RuntimeException('campaign_rule_job_type_unavailable');
            $version=$pdo->prepare('SELECT COALESCE(MAX(proposal_version_no),0)+1 FROM campaign_rule_extraction_batches WHERE guideline_version_id=? FOR UPDATE');
            $version->execute([$guidelineVersionId]); $proposalVersion=(int)$version->fetchColumn();
            $context=[
                'schema'=>self::CONTEXT_SCHEMA_VERSION,'workspace_id'=>(int)$access['workspace_id'],
                'project_id'=>$projectId,'guideline_version_id'=>$guidelineVersionId,
                'requested_by_user_id'=>$userId,'request_id'=>$requestId,
                'extracted_text_sha256'=>(string)$guideline['extracted_sha256'],
                'prompt_version'=>self::PROMPT_VERSION,'proposal_schema_version'=>self::PROPOSAL_SCHEMA_VERSION,
                'batch_schema_version'=>self::BATCH_SCHEMA_VERSION,'policy_version'=>self::POLICY_VERSION,
                'model_provider'=>self::MODEL_PROVIDER,'model_name'=>self::MODEL_NAME,'model_revision'=>self::MODEL_REVISION,
                'release_snapshot_id'=>(int)$snapshot['release_snapshot_id'],'release_manifest_checksum'=>(string)$snapshot['manifest_checksum'],
            ];
            $job=$pdo->prepare("INSERT INTO processing_jobs(project_id,guideline_version_id,job_type_id,job_status_id,requested_by_user_id,request_id,context_schema_version,input_config,stage_key,priority,max_attempts,timeout_seconds) VALUES(?,?,?,?,?,?,'campaign-rule-context.v1',?,'queued',90,3,600)");
            $job->execute([$projectId,$guidelineVersionId,(int)$type,(int)$queued,$userId,$requestId,json_encode($context,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES)]);
            $jobId=(int)$pdo->lastInsertId();
            $pdo->prepare('UPDATE processing_jobs SET release_snapshot_id=? WHERE processing_job_id=?')->execute([(int)$snapshot['release_snapshot_id'],$jobId]);
            $context['processing_job_id']=$jobId;
            $dependency=['takeclipps_worker'=>'campaign-rule-worker.v1','f04_parser'=>(string)$guideline['parser_version'],'f36_boundary'=>'edit-plan.v1','f38_contract'=>'specialist-stage-contract.v1','f58_policy'=>'job-policy.v1'];
            $hardware=['availability'=>'unavailable','runtime'=>'ollama-local','reason'=>'The Ollama API does not expose the exact execution device deterministically; evaluation hardware is recorded separately.'];
            $batch=$pdo->prepare(
                "INSERT INTO campaign_rule_extraction_batches(workspace_id,project_id,guideline_version_id,requested_by_user_id,request_id,processing_job_id,release_snapshot_id,proposal_version_no,prompt_version,model_provider,model_name,model_revision,policy_version,parser_version,dependency_versions,hardware_version,dataset_version,extracted_text_sha256,exact_context,release_manifest_checksum,status)
                 VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?, 'queued')"
            );
            $batch->execute([(int)$access['workspace_id'],$projectId,$guidelineVersionId,$userId,$requestId,$jobId,(int)$snapshot['release_snapshot_id'],$proposalVersion,self::PROMPT_VERSION,self::MODEL_PROVIDER,self::MODEL_NAME,self::MODEL_REVISION,self::POLICY_VERSION,(string)$guideline['parser_version'],json_encode($dependency,JSON_THROW_ON_ERROR),json_encode($hardware,JSON_THROW_ON_ERROR),'not-applicable:user-guideline',(string)$guideline['extracted_sha256'],json_encode($context,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES),(string)$snapshot['manifest_checksum']]);
            $batchId=(int)$pdo->lastInsertId();
            self::event($pdo,$batchId,'submitted','user',(string)$userId,null,'queued',['trusted_context_source'=>'server','confirmed_rule_count'=>0]);
            JobService::recordSubmission($pdo,$jobId,$userId,'campaign_rule_extract');
            $pdo->commit();
            return ['campaign_rule_extraction_batch_id'=>$batchId,'project_id'=>$projectId,'guideline_version_id'=>$guidelineVersionId,'proposal_version_no'=>$proposalVersion,'processing_job_id'=>$jobId,'release_snapshot_id'=>(int)$snapshot['release_snapshot_id'],'status'=>'queued','request_id'=>$requestId,'idempotent_replay'=>false,'rules_are_proposals'=>true,'enforceable_rule_count'=>0];
        } catch(Throwable $exception) {
            if($pdo->inTransaction()) $pdo->rollBack();
            if($exception instanceof PDOException && (string)$exception->getCode()==='23000') {
                $prior=self::findByRequest($pdo,(int)$access['workspace_id'],$userId,$requestId);
                if($prior) return self::priorOrConflict($prior,$projectId,$guidelineVersionId,$requestId);
            }
            throw $exception;
        }
    }

    public static function listing(PDO $pdo,int $projectId,int $userId,?int $guidelineVersionId=null,?int $batchId=null):array
    {
        $access=GuidelineService::projectAccess($pdo,$projectId,$userId);
        $params=[$projectId,(int)$access['workspace_id']];
        $where='b.project_id=? AND b.workspace_id=?';
        if($guidelineVersionId){$where.=' AND b.guideline_version_id=?';$params[]=$guidelineVersionId;}
        if($batchId){$where.=' AND b.campaign_rule_extraction_batch_id=?';$params[]=$batchId;}
        $query=$pdo->prepare(
            "SELECT b.*,js.status_key AS job_status,j.stage_key,j.progress_percent,j.error_code AS job_error_code,j.error_message AS job_error_message
             FROM campaign_rule_extraction_batches b JOIN processing_jobs j ON j.processing_job_id=b.processing_job_id
             JOIN job_statuses js ON js.job_status_id=j.job_status_id WHERE {$where}
             ORDER BY b.campaign_rule_extraction_batch_id DESC LIMIT 50"
        );
        $query->execute($params); $batches=[];
        foreach($query->fetchAll() as $row){
            $id=(int)$row['campaign_rule_extraction_batch_id'];
            $rules=$pdo->prepare(
                'SELECT rp.campaign_rule_proposal_id,rp.ordinal_no,rp.category,rp.normalized_wording,rp.applicability_scope,rp.applicability,rp.severity,rp.confidence,rp.uncertainty,rp.evidence_kind,rp.supporting_quote,rp.predicate_key,rp.operator_key,rp.proposed_action,rp.conflict_group,rp.duplicate_of_ordinal,rp.sort_key,ga.ordinal_no AS anchor_ordinal,ga.page_number,ga.section_label,ga.char_start,ga.char_end,ga.anchor_sha256
                 FROM campaign_rule_proposals rp JOIN guideline_text_anchors ga ON ga.guideline_text_anchor_id=rp.guideline_text_anchor_id
                 WHERE rp.campaign_rule_extraction_batch_id=? ORDER BY rp.ordinal_no'
            );
            $rules->execute([$id]); $proposals=[];
            foreach($rules->fetchAll() as $proposal){
                foreach(['campaign_rule_proposal_id','ordinal_no','anchor_ordinal','page_number','char_start','char_end','duplicate_of_ordinal'] as $key) if($proposal[$key]!==null)$proposal[$key]=(int)$proposal[$key];
                $proposal['confidence']=(float)$proposal['confidence'];
                $proposal['applicability']=json_decode((string)$proposal['applicability'],true,32,JSON_THROW_ON_ERROR);
                $proposal['is_inferred']=$proposal['evidence_kind']==='inferred'; $proposal['is_confirmed']=false; $proposals[]=$proposal;
            }
            foreach(['campaign_rule_extraction_batch_id','workspace_id','project_id','guideline_version_id','requested_by_user_id','processing_job_id','release_snapshot_id','proposal_version_no','proposal_count'] as $key)$row[$key]=(int)$row[$key];
            $row['progress_percent']=(float)$row['progress_percent'];
            $row['exact_context']=json_decode((string)$row['exact_context'],true,32,JSON_THROW_ON_ERROR);
            $row['proposals']=$proposals; $row['rules_are_proposals']=true; $row['enforceable_rule_count']=0;
            $job=JobService::snapshot($pdo,(int)$row['processing_job_id'],$userId); $row['available_actions']=$job['available_actions']??['cancel'=>false,'retry'=>false];
            $batches[]=$row;
        }
        return ['project_id'=>$projectId,'guideline_version_id'=>$guidelineVersionId,'can_manage'=>(bool)$access['can_manage'],'proposal_schema_version'=>self::PROPOSAL_SCHEMA_VERSION,'prompt_version'=>self::PROMPT_VERSION,'rules_are_proposals'=>true,'enforceable_rule_count'=>0,'batches'=>$batches];
    }

    private static function findByRequest(PDO $pdo,int $workspaceId,int $userId,string $requestId):?array
    {
        $query=$pdo->prepare('SELECT campaign_rule_extraction_batch_id,workspace_id,project_id,guideline_version_id,proposal_version_no,processing_job_id,release_snapshot_id,status FROM campaign_rule_extraction_batches WHERE workspace_id=? AND requested_by_user_id=? AND request_id=?');
        $query->execute([$workspaceId,$userId,$requestId]); return $query->fetch()?:null;
    }

    private static function priorOrConflict(array $prior,int $projectId,int $guidelineVersionId,string $requestId):array
    {
        if((int)$prior['project_id']!==$projectId || (int)$prior['guideline_version_id']!==$guidelineVersionId) throw new DomainException('idempotency_conflict');
        return ['campaign_rule_extraction_batch_id'=>(int)$prior['campaign_rule_extraction_batch_id'],'project_id'=>$projectId,'guideline_version_id'=>$guidelineVersionId,'proposal_version_no'=>(int)$prior['proposal_version_no'],'processing_job_id'=>(int)$prior['processing_job_id'],'release_snapshot_id'=>(int)$prior['release_snapshot_id'],'status'=>$prior['status'],'request_id'=>$requestId,'idempotent_replay'=>true,'rules_are_proposals'=>true,'enforceable_rule_count'=>0];
    }

    private static function event(PDO $pdo,int $batchId,string $type,string $actorType,string $actorId,?string $from,?string $to,array $data):void
    {
        $number=(int)$pdo->query('SELECT COALESCE(MAX(event_no),0)+1 FROM campaign_rule_extraction_events WHERE campaign_rule_extraction_batch_id='.(int)$batchId.' FOR UPDATE')->fetchColumn();
        $pdo->prepare('INSERT INTO campaign_rule_extraction_events(campaign_rule_extraction_batch_id,event_no,event_type,actor_type,actor_id,status_from,status_to,event_data) VALUES(?,?,?,?,?,?,?,?)')->execute([$batchId,$number,$type,$actorType,$actorId,$from,$to,json_encode($data,JSON_THROW_ON_ERROR)]);
    }
}
