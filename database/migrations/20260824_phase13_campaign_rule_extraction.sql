-- F05 AI Campaign Rule Extraction
CREATE TABLE IF NOT EXISTS guideline_text_anchors (
  guideline_text_anchor_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  anchor_schema_version VARCHAR(48) NOT NULL DEFAULT 'guideline-anchor.v1',
  ordinal_no INT UNSIGNED NOT NULL,
  page_number INT UNSIGNED NULL,
  section_label VARCHAR(255) NULL,
  char_start INT UNSIGNED NOT NULL,
  char_end INT UNSIGNED NOT NULL,
  anchor_text VARCHAR(4000) NOT NULL,
  anchor_sha256 CHAR(64) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_guideline_anchor_ordinal (guideline_version_id,ordinal_no),
  UNIQUE KEY uq_guideline_anchor_context (guideline_text_anchor_id,workspace_id,project_id,guideline_version_id),
  CONSTRAINT fk_guideline_anchor_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_guideline_anchor_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_anchor_version_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  CONSTRAINT ck_guideline_anchor_bounds CHECK (char_end > char_start AND anchor_sha256 REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS campaign_rule_extraction_batches (
  campaign_rule_extraction_batch_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  processing_job_id BIGINT UNSIGNED NOT NULL,
  release_snapshot_id BIGINT UNSIGNED NOT NULL,
  proposal_version_no INT UNSIGNED NOT NULL,
  batch_schema_version VARCHAR(48) NOT NULL DEFAULT 'campaign-rule-batch.v1',
  proposal_schema_version VARCHAR(48) NOT NULL DEFAULT 'campaign-rule-proposal.v1',
  context_schema_version VARCHAR(48) NOT NULL DEFAULT 'campaign-rule-context.v1',
  prompt_version VARCHAR(80) NOT NULL,
  model_provider VARCHAR(48) NOT NULL,
  model_name VARCHAR(160) NOT NULL,
  model_revision VARCHAR(160) NOT NULL,
  policy_version VARCHAR(80) NOT NULL,
  parser_version VARCHAR(80) NOT NULL,
  dependency_versions JSON NOT NULL,
  hardware_version JSON NOT NULL,
  dataset_version VARCHAR(160) NOT NULL,
  extracted_text_sha256 CHAR(64) NOT NULL,
  exact_context JSON NOT NULL,
  release_manifest_checksum CHAR(64) NOT NULL,
  status ENUM('queued','running','succeeded','failed','cancelled','needs_review','dead_lettered') NOT NULL DEFAULT 'queued',
  proposal_count SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  proposal_batch_checksum CHAR(64) NULL,
  error_code VARCHAR(80) NULL,
  error_message VARCHAR(1000) NULL,
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_batch_request (workspace_id,requested_by_user_id,request_id),
  UNIQUE KEY uq_rule_batch_job (processing_job_id),
  UNIQUE KEY uq_rule_batch_version (guideline_version_id,proposal_version_no),
  UNIQUE KEY uq_rule_batch_context (campaign_rule_extraction_batch_id,workspace_id,project_id,guideline_version_id),
  INDEX ix_rule_batch_project (workspace_id,project_id,guideline_version_id,created_at),
  CONSTRAINT fk_rule_batch_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_rule_batch_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_batch_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  CONSTRAINT fk_rule_batch_requester FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_rule_batch_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id),
  CONSTRAINT fk_rule_batch_release FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id),
  CONSTRAINT ck_rule_batch_json CHECK (JSON_VALID(dependency_versions) AND JSON_VALID(hardware_version) AND JSON_VALID(exact_context)),
  CONSTRAINT ck_rule_batch_hashes CHECK (extracted_text_sha256 REGEXP '^[0-9a-f]{64}$' AND release_manifest_checksum REGEXP '^[0-9a-f]{64}$' AND (proposal_batch_checksum IS NULL OR proposal_batch_checksum REGEXP '^[0-9a-f]{64}$'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS campaign_rule_proposals (
  campaign_rule_proposal_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_extraction_batch_id BIGINT UNSIGNED NOT NULL,
  guideline_text_anchor_id BIGINT UNSIGNED NOT NULL,
  ordinal_no SMALLINT UNSIGNED NOT NULL,
  proposal_schema_version VARCHAR(48) NOT NULL DEFAULT 'campaign-rule-proposal.v1',
  category ENUM('Mandatory','Preferred','Avoid','Prohibited') NOT NULL,
  normalized_wording VARCHAR(500) NOT NULL,
  applicability_scope ENUM('all_clips','opening','captions','audio','visual','platform','custom') NOT NULL,
  applicability JSON NOT NULL,
  severity ENUM('critical','high','medium','low','unspecified') NOT NULL,
  confidence DECIMAL(7,6) NOT NULL,
  uncertainty ENUM('clear','uncertain','inferred') NOT NULL,
  evidence_kind ENUM('direct','inferred') NOT NULL,
  supporting_quote VARCHAR(500) NULL,
  predicate_key VARCHAR(48) NOT NULL,
  operator_key VARCHAR(32) NOT NULL,
  proposed_action VARCHAR(32) NOT NULL,
  normalized_hash CHAR(64) NOT NULL,
  conflict_group VARCHAR(40) NULL,
  duplicate_of_ordinal SMALLINT UNSIGNED NULL,
  sort_key VARCHAR(700) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_proposal_ordinal (campaign_rule_extraction_batch_id,ordinal_no),
  UNIQUE KEY uq_rule_proposal_normalized (campaign_rule_extraction_batch_id,normalized_hash),
  INDEX ix_rule_proposal_category (campaign_rule_extraction_batch_id,category,ordinal_no),
  CONSTRAINT fk_rule_proposal_batch FOREIGN KEY (campaign_rule_extraction_batch_id) REFERENCES campaign_rule_extraction_batches(campaign_rule_extraction_batch_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_proposal_anchor FOREIGN KEY (guideline_text_anchor_id) REFERENCES guideline_text_anchors(guideline_text_anchor_id),
  CONSTRAINT ck_rule_proposal_json CHECK (JSON_VALID(applicability) AND confidence BETWEEN 0 AND 1 AND normalized_hash REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_rule_proposal_evidence CHECK ((evidence_kind='direct' AND supporting_quote IS NOT NULL AND uncertainty<>'inferred') OR (evidence_kind='inferred' AND supporting_quote IS NULL AND uncertainty='inferred'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS campaign_rule_extraction_stage_runs (
  campaign_rule_extraction_stage_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_extraction_batch_id BIGINT UNSIGNED NOT NULL,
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
  cache_identity CHAR(64) NOT NULL,
  input_hash CHAR(64) NOT NULL,
  is_required BOOLEAN NOT NULL,
  failure_policy VARCHAR(48) NOT NULL,
  status ENUM('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  evidence_status ENUM('complete','partial','unavailable') NOT NULL DEFAULT 'unavailable',
  output_metadata JSON NULL,
  failure_code VARCHAR(80) NULL,
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  UNIQUE KEY uq_rule_stage (campaign_rule_extraction_batch_id,stage_key),
  CONSTRAINT fk_rule_stage_batch FOREIGN KEY (campaign_rule_extraction_batch_id) REFERENCES campaign_rule_extraction_batches(campaign_rule_extraction_batch_id) ON DELETE CASCADE,
  CONSTRAINT ck_rule_stage_json CHECK ((checkpoint_data IS NULL OR JSON_VALID(checkpoint_data)) AND JSON_VALID(resource_profile) AND (output_metadata IS NULL OR JSON_VALID(output_metadata)) AND cache_identity REGEXP '^[0-9a-f]{64}$' AND input_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS campaign_rule_extraction_events (
  campaign_rule_extraction_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_extraction_batch_id BIGINT UNSIGNED NOT NULL,
  event_no INT UNSIGNED NOT NULL,
  event_type VARCHAR(48) NOT NULL,
  actor_type ENUM('user','worker','system') NOT NULL,
  actor_id VARCHAR(96) NOT NULL,
  status_from VARCHAR(32) NULL,
  status_to VARCHAR(32) NULL,
  event_data JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_event (campaign_rule_extraction_batch_id,event_no),
  CONSTRAINT fk_rule_event_batch FOREIGN KEY (campaign_rule_extraction_batch_id) REFERENCES campaign_rule_extraction_batches(campaign_rule_extraction_batch_id) ON DELETE CASCADE,
  CONSTRAINT ck_rule_event_json CHECK (JSON_VALID(event_data))
) ENGINE=InnoDB;

INSERT INTO job_types(type_key,display_name)
SELECT 'campaign_rule_extract','Extract proposed campaign rules'
WHERE NOT EXISTS (SELECT 1 FROM job_types WHERE type_key='campaign_rule_extract');

INSERT INTO job_stage_policies(job_type_id,policy_version,stage_key,stage_order,completed_progress_percent,retry_safe,checkpoint_key,timeout_seconds,max_attempts,cancellation_mode,backoff_base_seconds,backoff_cap_seconds,resource_limits)
SELECT jt.job_type_id,'job-policy.v1',st.stage_key,st.stage_order,st.progress,st.retry_safe,'completed_stage',st.timeout_seconds,3,st.cancel_mode,5,60,
       JSON_OBJECT('wall_seconds',600,'memory_mb',1024,'output_bytes',10485760)
FROM job_types jt
JOIN (
  SELECT 'queued' stage_key,0 stage_order,0 progress,TRUE retry_safe,600 timeout_seconds,'cooperative' cancel_mode UNION ALL
  SELECT 'claimed',1,0,TRUE,600,'cooperative' UNION ALL
  SELECT 'context_freeze',2,5,TRUE,60,'cooperative' UNION ALL
  SELECT 'anchor_index',3,15,TRUE,120,'cooperative' UNION ALL
  SELECT 'qwen_rule_synthesis',4,40,TRUE,480,'cooperative' UNION ALL
  SELECT 'proposal_validation',5,70,TRUE,120,'cooperative' UNION ALL
  SELECT 'conflict_linking',6,80,TRUE,60,'cooperative' UNION ALL
  SELECT 'proposal_persistence',7,95,TRUE,120,'cooperative' UNION ALL
  SELECT 'complete',8,100,FALSE,300,'disabled'
) st
WHERE jt.type_key='campaign_rule_extract'
ON DUPLICATE KEY UPDATE stage_order=VALUES(stage_order),completed_progress_percent=VALUES(completed_progress_percent),retry_safe=VALUES(retry_safe),timeout_seconds=VALUES(timeout_seconds),cancellation_mode=VALUES(cancellation_mode),resource_limits=VALUES(resource_limits);

DROP TRIGGER IF EXISTS trg_guideline_text_anchors_immutable;
CREATE TRIGGER trg_guideline_text_anchors_immutable BEFORE UPDATE ON guideline_text_anchors
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='guideline_text_anchors are immutable';
DROP TRIGGER IF EXISTS trg_campaign_rule_proposals_immutable;
CREATE TRIGGER trg_campaign_rule_proposals_immutable BEFORE UPDATE ON campaign_rule_proposals
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_proposals are immutable';
DROP TRIGGER IF EXISTS trg_campaign_rule_events_immutable;
CREATE TRIGGER trg_campaign_rule_events_immutable BEFORE UPDATE ON campaign_rule_extraction_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_extraction_events are immutable';
DROP TRIGGER IF EXISTS trg_campaign_rule_batch_frozen_context;
DELIMITER $$
CREATE TRIGGER trg_campaign_rule_batch_frozen_context BEFORE UPDATE ON campaign_rule_extraction_batches
FOR EACH ROW
BEGIN
  IF NOT (
    OLD.workspace_id <=> NEW.workspace_id AND OLD.project_id <=> NEW.project_id AND
    OLD.guideline_version_id <=> NEW.guideline_version_id AND OLD.requested_by_user_id <=> NEW.requested_by_user_id AND
    OLD.request_id <=> NEW.request_id AND OLD.processing_job_id <=> NEW.processing_job_id AND
    OLD.release_snapshot_id <=> NEW.release_snapshot_id AND OLD.proposal_version_no <=> NEW.proposal_version_no AND
    OLD.batch_schema_version <=> NEW.batch_schema_version AND OLD.proposal_schema_version <=> NEW.proposal_schema_version AND
    OLD.context_schema_version <=> NEW.context_schema_version AND OLD.prompt_version <=> NEW.prompt_version AND
    OLD.model_provider <=> NEW.model_provider AND OLD.model_name <=> NEW.model_name AND OLD.model_revision <=> NEW.model_revision AND
    OLD.policy_version <=> NEW.policy_version AND OLD.parser_version <=> NEW.parser_version AND
    OLD.dependency_versions <=> NEW.dependency_versions AND OLD.hardware_version <=> NEW.hardware_version AND
    OLD.dataset_version <=> NEW.dataset_version AND OLD.extracted_text_sha256 <=> NEW.extracted_text_sha256 AND
    OLD.exact_context <=> NEW.exact_context AND OLD.release_manifest_checksum <=> NEW.release_manifest_checksum
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign rule extraction context is immutable';
  END IF;
END$$
DELIMITER ;
