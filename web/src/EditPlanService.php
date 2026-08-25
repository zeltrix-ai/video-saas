<?php
declare(strict_types=1);

final class EditPlanConflict extends RuntimeException
{
    public function __construct(public readonly string $errorCode, string $message)
    {
        parent::__construct($message);
    }
}

final class EditPlanService
{
    public const UNTRUSTED_CONTEXT_FIELDS = [
        'user_id','workspace_id','account_id','project_id','video_id','media_asset_id','clip_candidate_id',
        'guideline_version_id','generation_run_id','processing_job_id','edit_version_id','release_snapshot_id',
        'project_defaults_revision','policy_version_id','request_id','context','status','plan_checksum',
    ];
    private const TOP_FIELDS = ['schema_version','actions','preserved_properties','assumptions','reason','confirmation_required'];
    private const ACTION_FIELDS = ['action_type','scope','parameters','reason','evidence'];
    private const EVIDENCE_FIELDS = ['kind','start_ms','end_ms','reference'];
    private const MANAGE_ROLES = ['owner','admin','editor'];
    private const PROPERTY_GROUPS = [
        'boundaries'=>['source_start_ms','source_end_ms'],'hook'=>['hook_text'],
        'captions'=>['captions_enabled','caption_style_id','caption_placement','source_text_policy','caption_cues'],
        'reframe'=>['reframe_mode'],'music'=>['music_asset_id','music_mix_percent','speech_ducking_enabled','beat_sync_strength'],
    ];
    private const ACTION_PROPERTIES = [
        'set_boundaries'=>['source_start_ms','source_end_ms'],'set_hook_text'=>['hook_text'],
        'set_caption_placement'=>['caption_placement'],'set_reframe_mode'=>['reframe_mode'],
        'set_music_mix'=>['music_mix_percent','speech_ducking_enabled'],
    ];
    private const PARAM_FIELDS = [
        'set_boundaries'=>['start_ms','end_ms'],'set_hook_text'=>['hook_text'],
        'set_caption_placement'=>['placement'],'set_reframe_mode'=>['mode'],
        'set_music_mix'=>['mix_percent','speech_ducking_enabled'],
    ];
    private const EXECUTABLE_FIELDS = ['command','shell','sql','path','url','ffmpeg','filter_graph','code','script','arguments','argv'];

    public static function authorizedCandidate(PDO $pdo, int $candidateId, int $userId): ?array
    {
        $statement=$pdo->prepare(
            "SELECT c.clip_candidate_id,c.title,gr.generation_run_id,gr.processing_job_id AS generation_processing_job_id,gr.release_snapshot_id,
                    gr.policy_version_id,gr.project_id,gr.video_id,p.workspace_id,p.videos_revision AS project_defaults_revision,
                    css.media_asset_id,css.media_asset_id AS source_asset_id,ma.duration_ms AS source_duration_ms,ma.sha256 AS source_checksum,
                    css.source_start_ms,css.source_end_ms,h.hook_text,t.language_code,rs.guideline_version_id,
                    e.edit_id,e.current_edit_version_id,ev.state_snapshot
             FROM clip_candidates c JOIN generation_runs gr ON gr.generation_run_id=c.generation_run_id
             JOIN projects p ON p.project_id=gr.project_id AND p.archived_at IS NULL
             JOIN workspace_members wm ON wm.workspace_id=p.workspace_id AND wm.user_id=?
             JOIN roles r ON r.role_id=wm.role_id
             JOIN clip_source_segments css ON css.clip_candidate_id=c.clip_candidate_id AND css.sequence_no=1
             JOIN project_videos pv ON pv.video_id=gr.video_id AND pv.project_id=gr.project_id AND pv.media_asset_id=css.media_asset_id AND pv.archived_at IS NULL
             JOIN media_assets ma ON ma.media_asset_id=css.media_asset_id AND ma.deleted_at IS NULL
             LEFT JOIN candidate_hooks h ON h.clip_candidate_id=c.clip_candidate_id AND h.is_selected=TRUE
             LEFT JOIN analysis_runs ar ON ar.project_id=gr.project_id AND ar.video_id=gr.video_id AND ar.status='succeeded'
             LEFT JOIN transcripts t ON t.analysis_run_id=ar.analysis_run_id
             LEFT JOIN release_snapshots rs ON rs.release_snapshot_id=gr.release_snapshot_id
             LEFT JOIN edits e ON e.clip_candidate_id=c.clip_candidate_id AND e.project_id=gr.project_id AND e.video_id=gr.video_id
             LEFT JOIN edit_versions ev ON ev.edit_version_id=e.current_edit_version_id
             WHERE c.clip_candidate_id=? AND r.role_key IN ('owner','admin','editor')
             ORDER BY t.transcript_id DESC LIMIT 1"
        );
        $statement->execute([$userId,$candidateId]); $candidate=$statement->fetch();
        if(!$candidate) return null;
        foreach(['clip_candidate_id','generation_run_id','generation_processing_job_id','release_snapshot_id','policy_version_id','project_id','video_id','workspace_id','project_defaults_revision','media_asset_id','source_asset_id','source_duration_ms','source_start_ms','source_end_ms','edit_id','current_edit_version_id','guideline_version_id'] as $key) {
            if(array_key_exists($key,$candidate) && $candidate[$key]!==null) $candidate[$key]=(int)$candidate[$key];
        }
        return $candidate;
    }

    public static function create(PDO $pdo,array $candidate,int $userId,string $requestId,string $idempotencyKey,array $proposal,?int $expectedParentId,array $locks=[]): array
    {
        if(!$pdo->inTransaction()) throw new LogicException('Plan creation requires a transaction.');
        self::identity($requestId,'request_id'); self::identity($idempotencyKey,'idempotency_key');
        $replay=$pdo->prepare('SELECT edit_plan_id FROM edit_plans WHERE workspace_id=? AND created_by_user_id=? AND (request_id=? OR idempotency_key=?)');
        $replay->execute([$candidate['workspace_id'],$userId,$requestId,$idempotencyKey]);
        if($prior=$replay->fetchColumn()) return self::get($pdo,(int)$prior,$userId)+['idempotent_replay'=>true];
        $current=$candidate['current_edit_version_id'] ?? null;
        if($current!==$expectedParentId) throw new EditPlanConflict('stale_edit_version','Refresh before creating this plan.');
        $base=self::baseState($candidate);
        $releaseId=$candidate['release_snapshot_id'] ?? null;
        if(!$releaseId) {
            $snapshot=ReleaseService::snapshotForNewWork($pdo,(int)$candidate['workspace_id'],$userId,'edit_plan',$requestId,['project_id'=>$candidate['project_id'],'video_id'=>$candidate['video_id'],'guideline_version_id'=>$candidate['guideline_version_id']??null]);
            $releaseId=(int)$snapshot['release_snapshot_id'];
        }
        $context=['schema_version'=>'context-envelope.v1','request_id'=>$requestId,'user_id'=>$userId,'workspace_id'=>(int)$candidate['workspace_id'],
            'project_id'=>(int)$candidate['project_id'],'video_id'=>(int)$candidate['video_id'],'media_asset_id'=>(int)$candidate['media_asset_id'],
            'clip_candidate_id'=>(int)$candidate['clip_candidate_id'],'edit_version_id'=>$expectedParentId,
            'guideline_version_id'=>self::nullableInt($candidate['guideline_version_id']??null),'generation_run_id'=>self::nullableInt($candidate['generation_run_id']??null),
            'processing_job_id'=>self::nullableInt($candidate['generation_processing_job_id']??null),'release_snapshot_id'=>$releaseId,
            'project_defaults_revision'=>self::nullableInt($candidate['project_defaults_revision']??null),'policy_version_id'=>self::nullableInt($candidate['policy_version_id']??null)];
        $validated=self::validateProposal($proposal,$context,$base,(int)$candidate['source_duration_ms'],$expectedParentId,$locks);
        $status=$validated['confirmation_required']?'awaiting_confirmation':'validated';
        $insert=$pdo->prepare('INSERT INTO edit_plans(workspace_id,project_id,video_id,media_asset_id,clip_candidate_id,guideline_version_id,generation_run_id,parent_edit_version_id,release_snapshot_id,policy_version_id,created_by_user_id,request_id,idempotency_key,exact_context,base_state,actions,affected_properties,preserved_properties,preserved_locks,evidence,assumptions,reason,confirmation_required,preview,plan_checksum,status) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
        $insert->execute([$context['workspace_id'],$context['project_id'],$context['video_id'],$context['media_asset_id'],$context['clip_candidate_id'],$context['guideline_version_id'],$context['generation_run_id'],$expectedParentId,$releaseId,$context['policy_version_id'],$userId,$requestId,$idempotencyKey,self::json($context),self::json($base),self::json($validated['actions']),self::json($validated['affected_properties']),self::json($validated['preserved_properties']),self::json($validated['preserved_locks']),self::json($validated['evidence']),self::json($validated['assumptions']),$validated['reason'],$validated['confirmation_required'],self::json($validated['preview']),$validated['plan_checksum'],$status]);
        $planId=(int)$pdo->lastInsertId();
        $actionInsert=$pdo->prepare('INSERT INTO edit_plan_actions(edit_plan_id,sequence_no,action_type,scope_key,start_ms,end_ms,parameters_json,evidence_json,reason) VALUES(?,?,?,?,?,?,?,?,?)');
        foreach($validated['actions'] as $index=>$action) {
            $interval=self::actionInterval($action);
            $actionInsert->execute([$planId,$index+1,$action['action_type'],$action['scope'],$interval[0],$interval[1],self::json($action['parameters']),self::json($action['evidence']),$action['reason']]);
        }
        self::event($pdo,$planId,'validated','system','edit-plan-engine.v1',null,$status,['plan_checksum'=>$validated['plan_checksum'],'release_snapshot_id'=>$releaseId]);
        return self::get($pdo,$planId,$userId)+['idempotent_replay'=>false];
    }

    public static function confirm(PDO $pdo,int $planId,int $userId): array
    {
        if(!$pdo->inTransaction()) throw new LogicException('Plan confirmation requires a transaction.');
        $plan=self::locked($pdo,$planId,$userId);
        if(in_array($plan['status'],['confirmed','executing','succeeded'],true)) return self::decode($plan)+['idempotent_replay'=>true];
        if($plan['status']!=='awaiting_confirmation') throw new EditPlanConflict('invalid_plan_state','This plan cannot be confirmed.');
        $pdo->prepare("UPDATE edit_plans SET status='confirmed',confirmed_by_user_id=?,confirmed_at=UTC_TIMESTAMP(3) WHERE edit_plan_id=? AND status='awaiting_confirmation'")->execute([$userId,$planId]);
        self::event($pdo,$planId,'confirmed','user',(string)$userId,'awaiting_confirmation','confirmed',[]);
        return self::get($pdo,$planId,$userId)+['idempotent_replay'=>false];
    }

    public static function execute(PDO $pdo,int $planId,int $userId,string $executionKey): array
    {
        if(!$pdo->inTransaction()) throw new LogicException('Plan execution requires a transaction.');
        self::identity($executionKey,'execution_idempotency_key');
        $plan=self::locked($pdo,$planId,$userId);
        $existing=$pdo->prepare('SELECT edit_plan_execution_id,processing_job_id,edit_version_id,outcome FROM edit_plan_executions WHERE edit_plan_id=? OR (workspace_id=? AND executed_by_user_id=? AND execution_idempotency_key=?)');
        $existing->execute([$planId,$plan['workspace_id'],$userId,$executionKey]);
        if($prior=$existing->fetch()) return ['edit_plan_id'=>$planId,'execution'=>$prior,'idempotent_replay'=>true];
        if($plan['confirmation_required'] && $plan['status']!=='confirmed') throw new EditPlanConflict('confirmation_required','Confirm this plan before applying it.');
        if(!in_array($plan['status'],['validated','confirmed'],true)) throw new EditPlanConflict('invalid_plan_state','This plan cannot be executed.');
        $candidate=self::authorizedCandidate($pdo,(int)$plan['clip_candidate_id'],$userId);
        if(!$candidate || (int)$candidate['workspace_id']!==(int)$plan['workspace_id'] || (int)$candidate['project_id']!==(int)$plan['project_id'] || (int)$candidate['video_id']!==(int)$plan['video_id'] || (int)$candidate['media_asset_id']!==(int)$plan['media_asset_id']) throw new EditPlanConflict('context_mismatch','The selected context no longer matches this plan.');
        $current=$candidate['current_edit_version_id']??null; $parent=$plan['parent_edit_version_id']===null?null:(int)$plan['parent_edit_version_id'];
        if($current!==$parent) throw new EditPlanConflict('stale_edit_version','A newer edit version exists. Refresh, merge, or retry.');
        $context=self::decodeJson($plan['exact_context']);
        if((int)$context['release_snapshot_id']!==(int)$plan['release_snapshot_id']) throw new EditPlanConflict('lineage_mismatch','The plan lineage is invalid.');
        $state=self::compileState(self::decodeJson($plan['base_state']),self::decodeJson($plan['actions']));
        $locks=self::decodeJson($plan['preserved_locks']);
        $pdo->prepare("UPDATE edit_plans SET status='executing' WHERE edit_plan_id=?")->execute([$planId]);
        self::event($pdo,$planId,'execution_started','user',(string)$userId,$plan['status'],'executing',['execution_key_hash'=>hash('sha256',$executionKey)]);
        $version=EditHistoryService::commit($pdo,$candidate,$userId,$parent,$executionKey,$state,'chat',true,'edit-plan:f36','apply_edit_plan',(string)$plan['reason'],$locks,null,'request');
        $job=self::queueRender($pdo,$candidate,$userId,$version,$executionKey,(int)$plan['release_snapshot_id'],$context);
        $call=['schema_version'=>'safe-tool-call.v1','tool'=>'edit_history.commit','arguments'=>['expected_parent_edit_version_id'=>$parent,'state_checksum'=>EditHistoryService::stateChecksum($state),'plan_checksum'=>$plan['plan_checksum']]];
        $effects=['edit_version_id'=>(int)$version['edit_version_id'],'processing_job_id'=>$job['processing_job_id'],'render_job_id'=>$job['render_job_id'],'affected_properties'=>self::decodeJson($plan['affected_properties']),'preserved_properties'=>self::decodeJson($plan['preserved_properties'])];
        $pdo->prepare("INSERT INTO edit_plan_executions(edit_plan_id,workspace_id,executed_by_user_id,execution_idempotency_key,processing_job_id,edit_version_id,tool_name,compiled_call,side_effects,outcome) VALUES(?,?,?,?,?,?, 'edit_history.commit',?,?,'succeeded')")->execute([$planId,$plan['workspace_id'],$userId,$executionKey,$job['processing_job_id'],$version['edit_version_id'],self::json($call),self::json($effects)]);
        $executionId=(int)$pdo->lastInsertId();
        $pdo->prepare("UPDATE edit_plans SET status='succeeded',executed_at=UTC_TIMESTAMP(3) WHERE edit_plan_id=?")->execute([$planId]);
        self::event($pdo,$planId,'execution_succeeded','system','edit-plan-engine.v1','executing','succeeded',$effects);
        ReleaseService::emitTelemetry($pdo,(int)$plan['workspace_id'],(int)$plan['release_snapshot_id'],'edit_plan','execution','success',(string)$plan['plan_checksum'],['operation'=>'edit_plan','stage'=>'execution','status'=>'succeeded'],['project_id'=>$plan['project_id'],'video_id'=>$plan['video_id'],'processing_job_id'=>$job['processing_job_id'],'edit_version_id'=>$version['edit_version_id'],'render_job_id'=>$job['render_job_id']]);
        return ['edit_plan_id'=>$planId,'edit_plan_execution_id'=>$executionId,'edit_version_id'=>(int)$version['edit_version_id'],'processing_job_id'=>$job['processing_job_id'],'render_job_id'=>$job['render_job_id'],'side_effects'=>$effects,'idempotent_replay'=>false];
    }

    public static function get(PDO $pdo,int $planId,int $userId): array
    {
        $q=$pdo->prepare("SELECT ep.*,u.display_name,(SELECT COUNT(*) FROM edit_plan_events epe WHERE epe.edit_plan_id=ep.edit_plan_id) event_count FROM edit_plans ep JOIN workspace_members wm ON wm.workspace_id=ep.workspace_id AND wm.user_id=? JOIN roles r ON r.role_id=wm.role_id JOIN users u ON u.user_id=ep.created_by_user_id WHERE ep.edit_plan_id=? AND ep.project_id=(SELECT project_id FROM project_videos WHERE video_id=ep.video_id) AND r.role_key IN ('owner','admin','editor')");
        $q->execute([$userId,$planId]); $plan=$q->fetch(); if(!$plan) throw new OutOfBoundsException('not_found');
        return self::decode($plan);
    }

    public static function validateProposal(array $proposal,array $context,array $baseState,int $durationMs,?int $currentVersionId,array $locks=[]): array
    {
        self::exactFields($proposal,self::TOP_FIELDS,'unknown_plan_field');
        if(array_diff(self::TOP_FIELDS,array_keys($proposal)) || ($proposal['schema_version']??null)!=='edit-plan-proposal.v1') throw new InvalidArgumentException('invalid_schema_version');
        if(($context['edit_version_id']??null)!==$currentVersionId) throw new EditPlanConflict('stale_edit_version','The plan parent is stale.');
        $rawActions=$proposal['actions']??null; if(!is_array($rawActions) || count($rawActions)<1 || count($rawActions)>12) throw new InvalidArgumentException('invalid_actions');
        $actions=[];$affected=[];$types=[];$allEvidence=[];
        foreach($rawActions as $action) {
            $normalized=self::validateAction($action,$durationMs); $type=$normalized['action_type'];
            if(isset($types[$type])) throw new InvalidArgumentException('incompatible_actions'); $types[$type]=true;
            $actions[]=$normalized; foreach(self::ACTION_PROPERTIES[$type] as $property) $affected[$property]=true;
            foreach($normalized['evidence'] as $evidence) $allEvidence[]=$evidence;
        }
        $affected=array_keys($affected); sort($affected,SORT_STRING);
        $locks=self::normalizeGroups($locks,'unsupported_lock');
        foreach($locks as $lock) if(array_intersect(self::PROPERTY_GROUPS[$lock],$affected)) throw new EditPlanConflict('lock_conflict',"The {$lock} lock would change.");
        $preserved=self::normalizeGroups($proposal['preserved_properties']??null,'invalid_preserved_properties');
        foreach($preserved as $group) if(array_intersect(self::PROPERTY_GROUPS[$group],$affected)) throw new InvalidArgumentException('preservation_conflict');
        $assumptions=$proposal['assumptions']??null; if(!is_array($assumptions)||count($assumptions)>12) throw new InvalidArgumentException('invalid_assumptions');
        $assumptions=array_map(static fn($value)=>self::text($value,'invalid_assumption',500),$assumptions);
        if(!is_bool($proposal['confirmation_required']??null)) throw new InvalidArgumentException('invalid_confirmation');
        $reason=self::text($proposal['reason']??null,'invalid_plan_reason',2000);
        $preview=['changes'=>array_map(static fn($a)=>['action_type'=>$a['action_type'],'scope'=>$a['scope'],'parameters'=>$a['parameters'],'affected_properties'=>self::ACTION_PROPERTIES[$a['action_type']],'evidence'=>$a['evidence']],$actions),'affected_properties'=>$affected,'preserved_properties'=>$preserved,'preserved_locks'=>$locks,'assumptions'=>$assumptions,'confirmation_required'=>$proposal['confirmation_required']];
        $trusted=['schema_version'=>'edit-plan.v1','proposal_schema_version'=>'edit-plan-proposal.v1','context'=>$context,'actions'=>$actions,'affected_properties'=>$affected,'preserved_properties'=>$preserved,'preserved_locks'=>$locks,'evidence'=>$allEvidence,'assumptions'=>$assumptions,'reason'=>$reason,'confirmation_required'=>$proposal['confirmation_required'],'preview'=>$preview];
        $checksum=hash('sha256',self::canonical($trusted));
        return $trusted+['plan_checksum'=>$checksum];
    }

    public static function compileState(array $state,array $actions): array
    {
        foreach($actions as $action) {
            $p=$action['parameters'];
            match($action['action_type']) {
                'set_boundaries'=>[$state['source_start_ms']=$p['start_ms'],$state['source_end_ms']=$p['end_ms']],
                'set_hook_text'=>$state['hook_text']=$p['hook_text'],
                'set_caption_placement'=>$state['caption_placement']=$p['placement'],
                'set_reframe_mode'=>$state['reframe_mode']=$p['mode'],
                'set_music_mix'=>[$state['music_mix_percent']=$p['mix_percent'],$state['speech_ducking_enabled']=$p['speech_ducking_enabled']],
                default=>throw new InvalidArgumentException('unknown_action'),
            };
        }
        return $state;
    }

    private static function validateAction(mixed $action,int $durationMs): array
    {
        if(!is_array($action)) throw new InvalidArgumentException('invalid_action'); self::exactFields($action,self::ACTION_FIELDS,'unknown_action_field');
        if(array_diff(self::ACTION_FIELDS,array_keys($action))) throw new InvalidArgumentException('missing_action_field');
        $type=(string)$action['action_type']; if(!isset(self::ACTION_PROPERTIES[$type])) throw new InvalidArgumentException('unknown_action');
        $scope=(string)$action['scope']; if(!in_array($scope,['clip','interval'],true)) throw new InvalidArgumentException('invalid_scope');
        $params=$action['parameters']; if(!is_array($params)) throw new InvalidArgumentException('invalid_parameters'); self::exactFields($params,self::PARAM_FIELDS[$type],'unsupported_parameter');
        if(array_diff(self::PARAM_FIELDS[$type],array_keys($params))) throw new InvalidArgumentException('missing_parameter');
        if($type==='set_boundaries') { $start=filter_var($params['start_ms'],FILTER_VALIDATE_INT);$end=filter_var($params['end_ms'],FILTER_VALIDATE_INT);if($start===false||$end===false||$start<0||$end<=$start||$end>$durationMs) throw new InvalidArgumentException('invalid_timestamp');$params=['start_ms'=>(int)$start,'end_ms'=>(int)$end]; }
        elseif($type==='set_hook_text') $params=['hook_text'=>self::text($params['hook_text'],'invalid_hook',500)];
        elseif($type==='set_caption_placement') { if(!in_array($params['placement'],['auto','top','bottom'],true)) throw new InvalidArgumentException('unsupported_parameter'); }
        elseif($type==='set_reframe_mode') { if(!in_array($params['mode'],['auto','speaker','face','object','manual'],true)) throw new InvalidArgumentException('unsupported_parameter'); }
        elseif($type==='set_music_mix') { if(!is_numeric($params['mix_percent'])||!is_bool($params['speech_ducking_enabled'])||(float)$params['mix_percent']<0||(float)$params['mix_percent']>100) throw new InvalidArgumentException('unsupported_parameter');$params=['mix_percent'=>round((float)$params['mix_percent'],2),'speech_ducking_enabled'=>$params['speech_ducking_enabled']]; }
        $evidence=$action['evidence'];if(!is_array($evidence)||count($evidence)<1||count($evidence)>12) throw new InvalidArgumentException('missing_evidence');
        $normalized=[];foreach($evidence as $item){if(!is_array($item))throw new InvalidArgumentException('invalid_evidence');self::exactFields($item,self::EVIDENCE_FIELDS,'unknown_evidence_field');if(array_diff(self::EVIDENCE_FIELDS,array_keys($item))||!in_array($item['kind'],['transcript','audio','visual','candidate','user_instruction'],true))throw new InvalidArgumentException('invalid_evidence');$start=filter_var($item['start_ms'],FILTER_VALIDATE_INT);$end=filter_var($item['end_ms'],FILTER_VALIDATE_INT);if($start===false||$end===false||$start<0||$end<=$start||$end>$durationMs)throw new InvalidArgumentException('invalid_evidence_bounds');$normalized[]=['kind'=>$item['kind'],'start_ms'=>(int)$start,'end_ms'=>(int)$end,'reference'=>self::text($item['reference'],'invalid_evidence',160)];}
        return ['action_type'=>$type,'scope'=>$scope,'parameters'=>$params,'reason'=>self::text($action['reason'],'invalid_action_reason',1000),'evidence'=>$normalized];
    }

    private static function queueRender(PDO $pdo,array $candidate,int $userId,array $version,string $requestId,int $releaseSnapshotId,array $context): array
    {
        $jobType=(int)$pdo->query("SELECT job_type_id FROM job_types WHERE type_key='render'")->fetchColumn();$queued=(int)$pdo->query("SELECT job_status_id FROM job_statuses WHERE status_key='queued'")->fetchColumn();
        $config=['edit_version_id'=>(int)$version['edit_version_id'],'beat_sync_strength'=>$version['state']['beat_sync_strength'],'context'=>$context,'edit_plan_id'=>null];
        $q=$pdo->prepare("INSERT INTO processing_jobs(project_id,video_id,release_snapshot_id,job_type_id,job_status_id,requested_by_user_id,request_id,context_schema_version,stage_key,input_config) VALUES(?,?,?,?,?,?,?,'context-envelope.v1','queued',?)");
        $q->execute([$candidate['project_id'],$candidate['video_id'],$releaseSnapshotId,$jobType,$queued,$userId,$requestId,self::json($config)]);$jobId=(int)$pdo->lastInsertId();JobService::recordSubmission($pdo,$jobId,$userId,'render');
        $q=$pdo->prepare("INSERT INTO render_jobs(project_id,video_id,edit_version_id,render_preset_id,processing_job_id,release_snapshot_id,status) VALUES(?,?,?,1,?,?,'queued')");$q->execute([$candidate['project_id'],$candidate['video_id'],$version['edit_version_id'],$jobId,$releaseSnapshotId]);$renderId=(int)$pdo->lastInsertId();
        $config['render_job_id']=$renderId;$pdo->prepare('UPDATE processing_jobs SET input_config=? WHERE processing_job_id=?')->execute([self::json($config),$jobId]);
        EditHistoryService::addQaReference($pdo,(int)$version['edit_version_id'],'processing_job',$jobId,$userId,['purpose'=>'edit_plan_render']);EditHistoryService::addQaReference($pdo,(int)$version['edit_version_id'],'render_job',$renderId,$userId,['status'=>'queued']);
        return ['processing_job_id'=>$jobId,'render_job_id'=>$renderId];
    }

    private static function baseState(array $candidate): array
    {
        if(!empty($candidate['state_snapshot'])) return self::decodeJson((string)$candidate['state_snapshot']);
        return ['schema_version'=>'edit-state.v1','source_start_ms'=>(int)$candidate['source_start_ms'],'source_end_ms'=>(int)$candidate['source_end_ms'],'hook_text'=>(string)($candidate['hook_text']??''),'captions_enabled'=>true,'caption_style_id'=>1,'caption_placement'=>'auto','source_text_policy'=>'auto','caption_cues'=>[],'reframe_mode'=>'auto','music_asset_id'=>null,'music_mix_percent'=>20.0,'speech_ducking_enabled'=>true,'beat_sync_strength'=>'balanced'];
    }
    private static function locked(PDO $pdo,int $planId,int $userId): array{$q=$pdo->prepare("SELECT ep.* FROM edit_plans ep JOIN workspace_members wm ON wm.workspace_id=ep.workspace_id AND wm.user_id=? JOIN roles r ON r.role_id=wm.role_id WHERE ep.edit_plan_id=? AND r.role_key IN ('owner','admin','editor') FOR UPDATE");$q->execute([$userId,$planId]);$plan=$q->fetch();if(!$plan)throw new OutOfBoundsException('not_found');return $plan;}
    private static function event(PDO $pdo,int $planId,string $type,string $actorType,string $actorId,?string $from,?string $to,array $data):void{$number=(int)$pdo->query('SELECT COALESCE(MAX(event_no),0)+1 FROM edit_plan_events WHERE edit_plan_id='.(int)$planId.' FOR UPDATE')->fetchColumn();$pdo->prepare('INSERT INTO edit_plan_events(edit_plan_id,event_no,event_type,actor_type,actor_id,status_from,status_to,event_data) VALUES(?,?,?,?,?,?,?,?)')->execute([$planId,$number,$type,$actorType,$actorId,$from,$to,self::json($data)]);}
    private static function decode(array $plan):array{foreach(['edit_plan_id','workspace_id','project_id','video_id','media_asset_id','clip_candidate_id','guideline_version_id','generation_run_id','parent_edit_version_id','release_snapshot_id','policy_version_id','created_by_user_id','confirmed_by_user_id','event_count'] as $key)if(array_key_exists($key,$plan)&&$plan[$key]!==null)$plan[$key]=(int)$plan[$key];foreach(['exact_context','base_state','actions','affected_properties','preserved_properties','preserved_locks','evidence','assumptions','preview'] as $key)if(isset($plan[$key])&&is_string($plan[$key]))$plan[$key]=self::decodeJson($plan[$key]);$plan['confirmation_required']=(bool)$plan['confirmation_required'];return $plan;}
    private static function actionInterval(array $action):array{if($action['action_type']==='set_boundaries')return[$action['parameters']['start_ms'],$action['parameters']['end_ms']];$starts=array_column($action['evidence'],'start_ms');$ends=array_column($action['evidence'],'end_ms');return[min($starts),max($ends)];}
    private static function normalizeGroups(mixed $groups,string $code):array{if(!is_array($groups))throw new InvalidArgumentException($code);$groups=array_values(array_unique(array_map('strval',$groups)));foreach($groups as $group)if(!isset(self::PROPERTY_GROUPS[$group]))throw new InvalidArgumentException($code);sort($groups,SORT_STRING);return $groups;}
    private static function exactFields(array $value,array $allowed,string $code):void{$unknown=array_diff(array_keys($value),$allowed);if(array_intersect($unknown,self::UNTRUSTED_CONTEXT_FIELDS))throw new InvalidArgumentException('model_supplied_trusted_identity');if(array_intersect($unknown,self::EXECUTABLE_FIELDS))throw new InvalidArgumentException('executable_parameter');if($unknown)throw new InvalidArgumentException($code);}
    private static function text(mixed $value,string $code,int $max):string{if(!is_string($value)||trim($value)===''||mb_strlen($value)>$max)throw new InvalidArgumentException($code);return trim($value);}
    private static function identity(string $value,string $field):void{if(!preg_match('/^[A-Za-z0-9][A-Za-z0-9._:-]{7,63}$/',$value))throw new InvalidArgumentException($field);}
    private static function nullableInt(mixed $value):?int{return $value===null||$value===''?null:(int)$value;}
    private static function json(mixed $value):string{return json_encode($value,JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE);}
    private static function decodeJson(string $value):array{$decoded=json_decode($value,true,64,JSON_THROW_ON_ERROR);if(!is_array($decoded))throw new RuntimeException('invalid_stored_plan');return $decoded;}
    private static function canonical(mixed $value):string{$sort=static function(mixed $item)use(&$sort):mixed{if(!is_array($item))return$item;if(!array_is_list($item))ksort($item,SORT_STRING);foreach($item as $k=>$v)$item[$k]=$sort($v);return$item;};return self::json($sort($value));}
}
