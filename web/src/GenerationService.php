<?php
declare(strict_types=1);

final class GenerationService
{
    public static function create(PDO $pdo, int $userId, array $video, string $requestId, array $body = [], string $jobType = 'generate'): array
    {
        if (!in_array($jobType,['generate','specialist_pipeline'],true)) throw new InvalidArgumentException('job_type');
        $projectId = (int)$video['project_id'];
        $videoId = (int)$video['video_id'];
        $existing = $pdo->prepare('SELECT j.processing_job_id,j.project_id,j.video_id,j.release_snapshot_id,j.campaign_rule_version_id,js.status_key,jt.type_key,gr.generation_run_id FROM processing_jobs j INNER JOIN job_statuses js ON js.job_status_id=j.job_status_id INNER JOIN job_types jt ON jt.job_type_id=j.job_type_id LEFT JOIN generation_runs gr ON gr.processing_job_id=j.processing_job_id WHERE j.requested_by_user_id=? AND j.request_id=?');
        $existing->execute([$userId,$requestId]);
        $prior = $existing->fetch();
        if ($prior) {
            if ((int)$prior['project_id'] !== $projectId || (int)$prior['video_id'] !== $videoId || (string)$prior['type_key'] !== $jobType || !$prior['generation_run_id']) throw new DomainException('idempotency_conflict');
            return ['processing_job_id'=>(int)$prior['processing_job_id'],'generation_run_id'=>(int)$prior['generation_run_id'],'release_snapshot_id'=>(int)$prior['release_snapshot_id'],'campaign_rule_version_id'=>$prior['campaign_rule_version_id']?(int)$prior['campaign_rule_version_id']:null,'project_id'=>$projectId,'video_id'=>$videoId,'request_id'=>$requestId,'status'=>$prior['status_key'],'idempotent_replay'=>true];
        }

        $effective = ProjectSettings::effective($pdo,$projectId,$videoId);
        $requestSettings = [];
        foreach (ProjectSettings::KEYS as $key) if (array_key_exists($key,$body)) $requestSettings[$key] = $body[$key];
        $snapshot = ProjectSettings::snapshot($effective['settings'],(int)$effective['project_defaults_revision'],$requestSettings);
        $requestedMode = $body['mode'] ?? 'simple';
        $mode = in_array($requestedMode,['simple','advanced'],true) ? $requestedMode : 'simple';
        $clipCountMode = (string)($body['clip_count_mode'] ?? $video['clip_count_mode']);
        if (!in_array($clipCountMode,['fixed','ai'],true)) throw new InvalidArgumentException('clip_count_mode');
        $count = $clipCountMode === 'ai' ? 5 : (int)($body['candidate_count'] ?? $video['requested_clip_count']);
        if ($count < 1 || $count > 5) throw new InvalidArgumentException('candidate_count');
        $guidelineQuery=$pdo->prepare('SELECT current_guideline_version_id FROM campaign_guidelines WHERE project_id=?');
        $guidelineQuery->execute([$projectId]); $guidelineVersionId=$guidelineQuery->fetchColumn() ?: null;
        $activeCampaignRules=CampaignRuleConfirmationService::activeVersionForGeneration($pdo,$projectId);
        $campaignRuleVersionId=$activeCampaignRules['campaign_rule_version_id']??null;
        if($activeCampaignRules)$guidelineVersionId=$activeCampaignRules['guideline_version_id'];
        $operation=$jobType==='specialist_pipeline'?'specialist_pipeline':'generation';
        $release=ReleaseService::snapshotForNewWork($pdo,(int)$video['workspace_id'],$userId,$operation,$requestId,['project_id'=>$projectId,'video_id'=>$videoId,'guideline_version_id'=>$guidelineVersionId,'campaign_rule_version_id'=>$campaignRuleVersionId]);
        $config = [
            'niche'=>mb_substr(trim((string)($body['niche'] ?? 'Detect automatically')),0,120),
            'additional_instructions'=>mb_substr(trim((string)($body['additional_instructions'] ?? '')),0,2000),
            'allow_generated_hooks'=>(bool)($body['allow_generated_hooks'] ?? true),'allow_b_roll'=>(bool)($body['allow_b_roll'] ?? true),
            'context'=>VideoContext::envelope($video,$userId,null,null,$requestId),'resolved_settings'=>$snapshot,
            'target_platform'=>$snapshot['target_platform'],'objective'=>$snapshot['objective'],'min_duration_ms'=>$snapshot['min_duration_ms'],'max_duration_ms'=>$snapshot['max_duration_ms'],
            'candidate_count'=>$count,'clip_count_mode'=>$clipCountMode,'edit_intensity'=>$snapshot['edit_intensity'],
            'campaign_rule_version_id'=>$campaignRuleVersionId,
            'campaign_rule_context_schema_version'=>CampaignRuleConfirmationService::CONFIRMATION_SCHEMA_VERSION,
            'campaign_rule_active_revision'=>$activeCampaignRules['active_revision']??null,
            'campaign_rule_payload_sha256'=>$activeCampaignRules['confirmation_payload_sha256']??null,
            'release_snapshot_id'=>$release['release_snapshot_id'],'release_manifest_checksum'=>$release['manifest_checksum'],
        ];
        $jobTypeId = (int)$pdo->query("SELECT job_type_id FROM job_types WHERE type_key=".$pdo->quote($jobType))->fetchColumn();
        $queuedStatusId = (int)$pdo->query("SELECT job_status_id FROM job_statuses WHERE status_key='queued'")->fetchColumn();
        $job = $pdo->prepare("INSERT INTO processing_jobs(project_id,video_id,guideline_version_id,campaign_rule_version_id,release_snapshot_id,job_type_id,job_status_id,requested_by_user_id,request_id,context_schema_version,stage_key,input_config) VALUES(?,?,?,?,?,?,?,?,?,'context-envelope.v1','queued',?)");
        $job->execute([$projectId,$videoId,$guidelineVersionId,$campaignRuleVersionId,$release['release_snapshot_id'],$jobTypeId,$queuedStatusId,$userId,$requestId,json_encode($config,JSON_THROW_ON_ERROR)]);
        $jobId = (int)$pdo->lastInsertId();
        JobService::recordSubmission($pdo,$jobId,$userId,$jobType);
        $qwenVersion = $pdo->query("SELECT v.ai_model_version_id FROM ai_model_versions v INNER JOIN ai_models m ON m.ai_model_id=v.ai_model_id WHERE m.model_key='qwen3-vl-local' AND v.status='production' LIMIT 1")->fetchColumn() ?: null;
        $rankVersion = $pdo->query("SELECT v.ai_model_version_id FROM ai_model_versions v INNER JOIN ai_models m ON m.ai_model_id=v.ai_model_id WHERE m.model_key='cliprank-rules' AND v.status='production' LIMIT 1")->fetchColumn() ?: null;
        $policyVersion = $pdo->query("SELECT pv.policy_version_id FROM policy_versions pv INNER JOIN system_policies sp ON sp.system_policy_id=pv.system_policy_id WHERE sp.policy_key='grounded-clip-generation' ORDER BY pv.policy_version_id DESC LIMIT 1")->fetchColumn() ?: null;
        $runSchema=$jobType==='specialist_pipeline'?'candidate-v2-specialist':'candidate-v1';
        $run = $pdo->prepare("INSERT INTO generation_runs(project_id,video_id,processing_job_id,campaign_rule_version_id,release_snapshot_id,requested_by_user_id,ai_model_version_id,ranking_model_version_id,policy_version_id,mode,schema_version,status) VALUES(?,?,?,?,?,?,?,?,?,?,?,'queued')");
        $run->execute([$projectId,$videoId,$jobId,$campaignRuleVersionId,$release['release_snapshot_id'],$userId,$qwenVersion,$rankVersion,$policyVersion,$mode,$runSchema]);
        $runId = (int)$pdo->lastInsertId();
        $input = $pdo->prepare('INSERT INTO generation_inputs(generation_run_id,target_platform,objective,min_duration_ms,max_duration_ms,requested_candidate_count,clip_count_mode,edit_intensity,caption_style_id,allow_b_roll,allow_generated_hooks,additional_instructions) VALUES(?,?,?,?,?,?,?,?,1,?,?,?)');
        $input->execute([$runId,$snapshot['target_platform'],$snapshot['objective'],$snapshot['min_duration_ms'],$snapshot['max_duration_ms'],$count,$clipCountMode,$snapshot['edit_intensity'],$config['allow_b_roll'],$config['allow_generated_hooks'],$config['additional_instructions'] ?: null]);
        $snapshotInsert = $pdo->prepare('INSERT INTO generation_setting_snapshots(generation_run_id,campaign_rule_version_id,schema_version,project_defaults_revision,target_platform,target_platform_source,objective,objective_source,min_duration_ms,min_duration_ms_source,max_duration_ms,max_duration_ms_source,edit_intensity,edit_intensity_source) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)');
        $snapshotInsert->execute([$runId,$campaignRuleVersionId,$snapshot['schema_version'],$snapshot['project_defaults_revision'],$snapshot['target_platform'],$snapshot['target_platform_source'],$snapshot['objective'],$snapshot['objective_source'],$snapshot['min_duration_ms'],$snapshot['min_duration_ms_source'],$snapshot['max_duration_ms'],$snapshot['max_duration_ms_source'],$snapshot['edit_intensity'],$snapshot['edit_intensity_source']]);
        $pdo->prepare("UPDATE project_videos SET status='analyzing' WHERE video_id=?")->execute([$videoId]);
        $analyzingId = (int)$pdo->query("SELECT project_status_id FROM project_statuses WHERE status_key='analyzing'")->fetchColumn();
        $pdo->prepare('UPDATE projects SET project_status_id=? WHERE project_id=?')->execute([$analyzingId,$projectId]);
        ReleaseService::emitTelemetry($pdo,(int)$video['workspace_id'],(int)$release['release_snapshot_id'],$operation,'submitted','info','video:'.$videoId,['operation'=>$operation,'stage'=>'queued','status'=>'queued'],['project_id'=>$projectId,'video_id'=>$videoId,'processing_job_id'=>$jobId,'generation_run_id'=>$runId]);
        return ['processing_job_id'=>$jobId,'generation_run_id'=>$runId,'release_snapshot_id'=>$release['release_snapshot_id'],'release_manifest_checksum'=>$release['manifest_checksum'],'campaign_rule_version_id'=>$campaignRuleVersionId,'campaign_rule_active_revision'=>$activeCampaignRules['active_revision']??null,'project_id'=>$projectId,'video_id'=>$videoId,'request_id'=>$requestId,'requested_clip_count'=>$count,'clip_count_mode'=>$clipCountMode,'job_type'=>$jobType,'pipeline_definition_version'=>$jobType==='specialist_pipeline'?'specialist-pipeline.v1':null,'status'=>'queued','idempotent_replay'=>false,'resolved_settings'=>$snapshot];
    }
}
