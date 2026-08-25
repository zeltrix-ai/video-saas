-- F36 Structured AI Edit Plan Engine + F38 Specialized Processing Pipeline
CREATE TABLE IF NOT EXISTS edit_plans (
  edit_plan_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  clip_candidate_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NULL,
  generation_run_id BIGINT UNSIGNED NULL,
  parent_edit_version_id BIGINT UNSIGNED NULL,
  release_snapshot_id BIGINT UNSIGNED NULL,
  policy_version_id BIGINT UNSIGNED NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  idempotency_key VARCHAR(64) NOT NULL,
  schema_version VARCHAR(48) NOT NULL DEFAULT 'edit-plan.v1',
  proposal_schema_version VARCHAR(48) NOT NULL DEFAULT 'edit-plan-proposal.v1',
  context_schema_version VARCHAR(48) NOT NULL DEFAULT 'context-envelope.v1',
  exact_context JSON NOT NULL,
  base_state JSON NOT NULL,
  actions JSON NOT NULL,
  affected_properties JSON NOT NULL,
  preserved_properties JSON NOT NULL,
  preserved_locks JSON NOT NULL,
  evidence JSON NOT NULL,
  assumptions JSON NOT NULL,
  reason TEXT NOT NULL,
  confirmation_required BOOLEAN NOT NULL,
  preview JSON NOT NULL,
  plan_checksum CHAR(64) NOT NULL,
  status ENUM('validated','awaiting_confirmation','confirmed','executing','succeeded','rejected','failed','cancelled') NOT NULL,
  validation_error_code VARCHAR(80) NULL,
  confirmed_by_user_id BIGINT UNSIGNED NULL,
  validated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  confirmed_at DATETIME(3) NULL,
  executed_at DATETIME(3) NULL,
  rejected_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_edit_plan_request (workspace_id,created_by_user_id,request_id),
  UNIQUE KEY uq_edit_plan_idempotency (workspace_id,created_by_user_id,idempotency_key),
  UNIQUE KEY uq_edit_plan_context (edit_plan_id,workspace_id,project_id,video_id),
  INDEX ix_edit_plan_clip_status (clip_candidate_id,status,created_at),
  INDEX fk_edit_plan_video_project (video_id,project_id),
  INDEX fk_edit_plan_guideline_project (guideline_version_id,project_id),
  CONSTRAINT fk_edit_plan_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_plan_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_plan_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_edit_plan_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT fk_edit_plan_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id),
  CONSTRAINT fk_edit_plan_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  CONSTRAINT fk_edit_plan_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id),
  CONSTRAINT fk_edit_plan_parent FOREIGN KEY (parent_edit_version_id) REFERENCES edit_versions(edit_version_id),
  CONSTRAINT fk_edit_plan_release FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id),
  CONSTRAINT fk_edit_plan_policy FOREIGN KEY (policy_version_id) REFERENCES policy_versions(policy_version_id),
  CONSTRAINT fk_edit_plan_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_edit_plan_confirmer FOREIGN KEY (confirmed_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_edit_plan_json CHECK (JSON_VALID(exact_context) AND JSON_VALID(base_state) AND JSON_VALID(actions) AND JSON_VALID(affected_properties) AND JSON_VALID(preserved_properties) AND JSON_VALID(preserved_locks) AND JSON_VALID(evidence) AND JSON_VALID(assumptions) AND JSON_VALID(preview) AND plan_checksum REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS edit_plan_actions (
  edit_plan_action_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_plan_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  action_schema_version VARCHAR(48) NOT NULL DEFAULT 'edit-plan-action.v1',
  action_type VARCHAR(48) NOT NULL,
  scope_key ENUM('clip','interval') NOT NULL,
  start_ms BIGINT UNSIGNED NULL,
  end_ms BIGINT UNSIGNED NULL,
  parameters_json JSON NOT NULL,
  evidence_json JSON NOT NULL,
  reason VARCHAR(1000) NOT NULL,
  UNIQUE KEY uq_edit_plan_action (edit_plan_id,sequence_no),
  CONSTRAINT fk_edit_plan_action_plan FOREIGN KEY (edit_plan_id) REFERENCES edit_plans(edit_plan_id) ON DELETE CASCADE,
  CONSTRAINT ck_edit_plan_action_json CHECK (JSON_VALID(parameters_json) AND JSON_VALID(evidence_json) AND (start_ms IS NULL OR end_ms > start_ms))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS edit_plan_executions (
  edit_plan_execution_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_plan_id BIGINT UNSIGNED NOT NULL,
  workspace_id BIGINT UNSIGNED NOT NULL,
  executed_by_user_id BIGINT UNSIGNED NOT NULL,
  execution_idempotency_key VARCHAR(64) NOT NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  edit_version_id BIGINT UNSIGNED NULL,
  tool_name VARCHAR(80) NOT NULL,
  tool_schema_version VARCHAR(48) NOT NULL DEFAULT 'safe-tool-call.v1',
  compiled_call JSON NOT NULL,
  side_effects JSON NOT NULL,
  outcome ENUM('succeeded','failed','cancelled') NOT NULL,
  error_code VARCHAR(80) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_edit_plan_once (edit_plan_id),
  UNIQUE KEY uq_edit_plan_execution_key (workspace_id,executed_by_user_id,execution_idempotency_key),
  CONSTRAINT fk_edit_plan_execution_plan FOREIGN KEY (edit_plan_id) REFERENCES edit_plans(edit_plan_id),
  CONSTRAINT fk_edit_plan_execution_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_edit_plan_execution_user FOREIGN KEY (executed_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_edit_plan_execution_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id),
  CONSTRAINT fk_edit_plan_execution_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id),
  CONSTRAINT ck_edit_plan_execution_json CHECK (JSON_VALID(compiled_call) AND JSON_VALID(side_effects))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS edit_plan_events (
  edit_plan_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_plan_id BIGINT UNSIGNED NOT NULL,
  event_no SMALLINT UNSIGNED NOT NULL,
  event_type VARCHAR(48) NOT NULL,
  actor_type ENUM('user','system','worker') NOT NULL,
  actor_id VARCHAR(96) NOT NULL,
  status_from VARCHAR(48) NULL,
  status_to VARCHAR(48) NULL,
  event_data JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_edit_plan_event (edit_plan_id,event_no),
  CONSTRAINT fk_edit_plan_event_plan FOREIGN KEY (edit_plan_id) REFERENCES edit_plans(edit_plan_id) ON DELETE CASCADE,
  CONSTRAINT ck_edit_plan_event_json CHECK (JSON_VALID(event_data))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS specialist_pipeline_runs (
  specialist_pipeline_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  processing_job_id BIGINT UNSIGNED NOT NULL,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  release_snapshot_id BIGINT UNSIGNED NOT NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  definition_version VARCHAR(48) NOT NULL DEFAULT 'specialist-pipeline.v1',
  context_schema_version VARCHAR(48) NOT NULL DEFAULT 'context-envelope.v1',
  source_checksum CHAR(64) NOT NULL,
  input_hash CHAR(64) NOT NULL,
  exact_context JSON NOT NULL,
  policy_version VARCHAR(48) NOT NULL DEFAULT 'pipeline-policy.v1',
  status ENUM('queued','running','succeeded','succeeded_partial','failed','cancelled','needs_review') NOT NULL DEFAULT 'queued',
  evidence_status ENUM('complete','partial','unavailable') NOT NULL DEFAULT 'unavailable',
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_specialist_pipeline_job (processing_job_id),
  UNIQUE KEY uq_specialist_pipeline_context (specialist_pipeline_run_id,workspace_id,project_id,video_id),
  INDEX ix_specialist_pipeline_video (workspace_id,project_id,video_id,created_at),
  CONSTRAINT fk_specialist_pipeline_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id),
  CONSTRAINT fk_specialist_pipeline_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_specialist_pipeline_project FOREIGN KEY (project_id) REFERENCES projects(project_id),
  CONSTRAINT fk_specialist_pipeline_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_specialist_pipeline_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT fk_specialist_pipeline_release FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id),
  CONSTRAINT fk_specialist_pipeline_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_specialist_pipeline_hashes CHECK (source_checksum REGEXP '^[0-9a-f]{64}$' AND input_hash REGEXP '^[0-9a-f]{64}$' AND JSON_VALID(exact_context))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS specialist_stage_runs (
  specialist_stage_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  specialist_pipeline_run_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  stage_key VARCHAR(48) NOT NULL,
  contract_schema_version VARCHAR(48) NOT NULL DEFAULT 'specialist-stage-contract.v1',
  input_schema_version VARCHAR(48) NOT NULL,
  output_schema_version VARCHAR(48) NOT NULL,
  component_key VARCHAR(80) NOT NULL,
  component_version VARCHAR(160) NOT NULL,
  model_revision VARCHAR(160) NULL,
  prompt_version VARCHAR(160) NULL,
  timeout_seconds INT UNSIGNED NOT NULL,
  retry_safe BOOLEAN NOT NULL,
  retry_policy VARCHAR(48) NOT NULL,
  attempt_limit TINYINT UNSIGNED NOT NULL,
  cancellation_behavior VARCHAR(48) NOT NULL,
  checkpoint_schema_version VARCHAR(48) NOT NULL,
  checkpoint_data JSON NULL,
  resource_profile JSON NOT NULL,
  cache_version VARCHAR(48) NOT NULL,
  cache_key CHAR(64) NOT NULL,
  input_hash CHAR(64) NOT NULL,
  is_required BOOLEAN NOT NULL,
  failure_policy VARCHAR(48) NOT NULL,
  status ENUM('queued','running','succeeded','cached','failed','skipped','cancelled') NOT NULL DEFAULT 'queued',
  evidence_status ENUM('complete','partial','unavailable') NOT NULL DEFAULT 'unavailable',
  output_data JSON NULL,
  failure_code VARCHAR(80) NULL,
  failure_data JSON NULL,
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  UNIQUE KEY uq_specialist_stage (specialist_pipeline_run_id,stage_key),
  INDEX ix_specialist_stage_cache (cache_key,status),
  CONSTRAINT fk_specialist_stage_pipeline FOREIGN KEY (specialist_pipeline_run_id) REFERENCES specialist_pipeline_runs(specialist_pipeline_run_id) ON DELETE CASCADE,
  CONSTRAINT ck_specialist_stage_json CHECK (JSON_VALID(resource_profile) AND (checkpoint_data IS NULL OR JSON_VALID(checkpoint_data)) AND (output_data IS NULL OR JSON_VALID(output_data)) AND (failure_data IS NULL OR JSON_VALID(failure_data)) AND cache_key REGEXP '^[0-9a-f]{64}$' AND input_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS specialist_stage_cache (
  specialist_stage_cache_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  source_checksum CHAR(64) NOT NULL,
  release_snapshot_id BIGINT UNSIGNED NOT NULL,
  stage_key VARCHAR(48) NOT NULL,
  cache_version VARCHAR(48) NOT NULL,
  component_version VARCHAR(160) NOT NULL,
  input_schema_version VARCHAR(48) NOT NULL,
  output_schema_version VARCHAR(48) NOT NULL,
  policy_version VARCHAR(48) NOT NULL,
  input_hash CHAR(64) NOT NULL,
  cache_key CHAR(64) NOT NULL,
  evidence_status ENUM('complete','partial','unavailable') NOT NULL,
  output_data JSON NOT NULL,
  created_by_pipeline_run_id BIGINT UNSIGNED NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  invalidated_at DATETIME(3) NULL,
  invalidation_reason VARCHAR(160) NULL,
  UNIQUE KEY uq_specialist_cache_key (cache_key),
  INDEX ix_specialist_cache_scope (workspace_id,project_id,video_id,stage_key,invalidated_at),
  CONSTRAINT fk_specialist_cache_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_specialist_cache_project FOREIGN KEY (project_id) REFERENCES projects(project_id),
  CONSTRAINT fk_specialist_cache_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_specialist_cache_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT fk_specialist_cache_release FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id),
  CONSTRAINT fk_specialist_cache_pipeline FOREIGN KEY (created_by_pipeline_run_id) REFERENCES specialist_pipeline_runs(specialist_pipeline_run_id),
  CONSTRAINT ck_specialist_cache_json CHECK (JSON_VALID(output_data) AND source_checksum REGEXP '^[0-9a-f]{64}$' AND input_hash REGEXP '^[0-9a-f]{64}$' AND cache_key REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS pipeline_qa_handoffs (
  pipeline_qa_handoff_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  specialist_pipeline_run_id BIGINT UNSIGNED NOT NULL,
  edit_plan_id BIGINT UNSIGNED NULL,
  edit_version_id BIGINT UNSIGNED NULL,
  render_job_id BIGINT UNSIGNED NULL,
  handoff_schema_version VARCHAR(48) NOT NULL DEFAULT 'clipguard-handoff.v1',
  evidence_status ENUM('complete','partial','unavailable') NOT NULL,
  required_checks JSON NOT NULL,
  evidence_index JSON NOT NULL,
  status ENUM('queued','ready','blocked','needs_review') NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_pipeline_qa_handoff (specialist_pipeline_run_id),
  CONSTRAINT fk_pipeline_qa_pipeline FOREIGN KEY (specialist_pipeline_run_id) REFERENCES specialist_pipeline_runs(specialist_pipeline_run_id),
  CONSTRAINT fk_pipeline_qa_plan FOREIGN KEY (edit_plan_id) REFERENCES edit_plans(edit_plan_id),
  CONSTRAINT fk_pipeline_qa_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id),
  CONSTRAINT fk_pipeline_qa_render FOREIGN KEY (render_job_id) REFERENCES render_jobs(render_job_id),
  CONSTRAINT ck_pipeline_qa_json CHECK (JSON_VALID(required_checks) AND JSON_VALID(evidence_index))
) ENGINE=InnoDB;

INSERT INTO job_types(type_key,display_name)
SELECT 'specialist_pipeline','Specialist processing pipeline'
WHERE NOT EXISTS (SELECT 1 FROM job_types WHERE type_key='specialist_pipeline');

INSERT INTO job_stage_policies(job_type_id,policy_version,stage_key,stage_order,completed_progress_percent,retry_safe,checkpoint_key,timeout_seconds,max_attempts,cancellation_mode,backoff_base_seconds,backoff_cap_seconds,resource_limits)
SELECT jt.job_type_id,'job-policy.v1',st.stage_key,st.stage_order,st.progress,st.retry_safe,'completed_stage',st.timeout_seconds,3,st.cancel_mode,5,60,
       JSON_OBJECT('wall_seconds',3600,'memory_mb',st.memory_mb,'output_bytes',st.output_bytes)
FROM job_types jt
JOIN (
  SELECT 'queued' stage_key,0 stage_order,0 progress,TRUE retry_safe,300 timeout_seconds,'cooperative' cancel_mode,8192 memory_mb,2147483648 output_bytes UNION ALL
  SELECT 'claimed',1,0,TRUE,300,'cooperative',8192,2147483648 UNION ALL
  SELECT 'media_probe',2,5,TRUE,120,'cooperative',8192,2147483648 UNION ALL
  SELECT 'preprocessing',3,10,TRUE,600,'cooperative',8192,2147483648 UNION ALL
  SELECT 'transcription',4,20,TRUE,1800,'cooperative',8192,2147483648 UNION ALL
  SELECT 'speaker_diarization',5,28,TRUE,900,'cooperative',8192,2147483648 UNION ALL
  SELECT 'visual_analysis',6,36,TRUE,900,'cooperative',8192,2147483648 UNION ALL
  SELECT 'evidence_normalization',7,45,TRUE,300,'cooperative',8192,2147483648 UNION ALL
  SELECT 'qwen_synthesis',8,55,TRUE,900,'cooperative',8192,2147483648 UNION ALL
  SELECT 'candidate_ranking',9,65,TRUE,300,'cooperative',8192,2147483648 UNION ALL
  SELECT 'structured_edit_planning',10,75,TRUE,300,'cooperative',8192,2147483648 UNION ALL
  SELECT 'deterministic_rendering',11,85,TRUE,1800,'cooperative',8192,2147483648 UNION ALL
  SELECT 'qa_handoff',12,95,TRUE,300,'cooperative',8192,2147483648 UNION ALL
  SELECT 'complete',13,100,FALSE,300,'disabled',8192,2147483648
) st
WHERE jt.type_key='specialist_pipeline'
ON DUPLICATE KEY UPDATE stage_order=VALUES(stage_order),completed_progress_percent=VALUES(completed_progress_percent),retry_safe=VALUES(retry_safe),timeout_seconds=VALUES(timeout_seconds),cancellation_mode=VALUES(cancellation_mode),resource_limits=VALUES(resource_limits);

DROP TRIGGER IF EXISTS trg_edit_plan_actions_immutable;
CREATE TRIGGER trg_edit_plan_actions_immutable BEFORE UPDATE ON edit_plan_actions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='edit_plan_actions are immutable';
DROP TRIGGER IF EXISTS trg_edit_plan_executions_immutable;
CREATE TRIGGER trg_edit_plan_executions_immutable BEFORE UPDATE ON edit_plan_executions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='edit_plan_executions are immutable';
DROP TRIGGER IF EXISTS trg_edit_plan_events_immutable;
CREATE TRIGGER trg_edit_plan_events_immutable BEFORE UPDATE ON edit_plan_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='edit_plan_events are immutable';
