-- F06: explicit user confirmation, immutable rule versions, and exact generation snapshots.

ALTER TABLE campaign_rule_proposals
  ADD UNIQUE KEY uq_rule_proposal_batch_identity (campaign_rule_proposal_id,campaign_rule_extraction_batch_id);

CREATE TABLE campaign_rule_review_drafts (
  campaign_rule_review_draft_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  campaign_guideline_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_extraction_batch_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_proposal_id BIGINT UNSIGNED NOT NULL,
  reviewed_by_user_id BIGINT UNSIGNED NOT NULL,
  decision ENUM('accepted','edited','rejected') NOT NULL,
  final_category ENUM('Mandatory','Preferred','Avoid','Prohibited') NOT NULL,
  final_wording VARCHAR(500) NOT NULL,
  final_applicability_scope ENUM('all_clips','opening','captions','audio','visual','platform','custom') NOT NULL,
  uncertainty_disposition ENUM('not_applicable','unresolved','explicitly_accepted','resolved') NOT NULL DEFAULT 'not_applicable',
  user_authored BOOLEAN NOT NULL DEFAULT FALSE,
  review_revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_review_user_proposal (reviewed_by_user_id,campaign_rule_proposal_id),
  UNIQUE KEY uq_rule_review_context (campaign_rule_review_draft_id,workspace_id,project_id,campaign_guideline_id,guideline_version_id,campaign_rule_extraction_batch_id),
  CONSTRAINT fk_rule_review_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_rule_review_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_review_campaign FOREIGN KEY (campaign_guideline_id) REFERENCES campaign_guidelines(campaign_guideline_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_review_guideline_campaign FOREIGN KEY (guideline_version_id,campaign_guideline_id) REFERENCES guideline_versions(guideline_version_id,campaign_guideline_id),
  CONSTRAINT fk_rule_review_batch_context FOREIGN KEY (campaign_rule_extraction_batch_id,workspace_id,project_id,guideline_version_id) REFERENCES campaign_rule_extraction_batches(campaign_rule_extraction_batch_id,workspace_id,project_id,guideline_version_id),
  CONSTRAINT fk_rule_review_proposal FOREIGN KEY (campaign_rule_proposal_id,campaign_rule_extraction_batch_id) REFERENCES campaign_rule_proposals(campaign_rule_proposal_id,campaign_rule_extraction_batch_id),
  CONSTRAINT fk_rule_review_user FOREIGN KEY (reviewed_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_versions (
  campaign_rule_version_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  campaign_guideline_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_extraction_batch_id BIGINT UNSIGNED NOT NULL,
  version_no INT UNSIGNED NOT NULL,
  parent_campaign_rule_version_id BIGINT UNSIGNED NULL,
  confirmed_by_user_id BIGINT UNSIGNED NOT NULL,
  confirmer_role_key VARCHAR(32) NOT NULL,
  confirmation_request_id VARCHAR(64) NOT NULL,
  request_fingerprint_sha256 CHAR(64) NOT NULL,
  confirmation_payload_sha256 CHAR(64) NOT NULL,
  confirmation_schema_version VARCHAR(48) NOT NULL DEFAULT 'campaign-rule-confirmation.v1',
  confirmed_rule_schema_version VARCHAR(48) NOT NULL DEFAULT 'confirmed-campaign-rule.v1',
  policy_version VARCHAR(80) NOT NULL DEFAULT 'campaign-rule-confirmation-policy.v1',
  extraction_proposal_schema_version VARCHAR(48) NOT NULL,
  extraction_prompt_version VARCHAR(80) NOT NULL,
  extraction_model_revision VARCHAR(160) NOT NULL,
  extraction_policy_version VARCHAR(80) NOT NULL,
  release_snapshot_id BIGINT UNSIGNED NOT NULL,
  exact_context JSON NOT NULL,
  proposal_count SMALLINT UNSIGNED NOT NULL,
  accepted_count SMALLINT UNSIGNED NOT NULL,
  edited_count SMALLINT UNSIGNED NOT NULL,
  rejected_count SMALLINT UNSIGNED NOT NULL,
  enforceable_count SMALLINT UNSIGNED NOT NULL,
  confirmed_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_campaign_rule_version_no (campaign_guideline_id,version_no),
  UNIQUE KEY uq_campaign_rule_confirmation_request (workspace_id,confirmed_by_user_id,confirmation_request_id),
  UNIQUE KEY uq_campaign_rule_version_context (campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id),
  UNIQUE KEY uq_campaign_rule_version_project (campaign_rule_version_id,project_id),
  CONSTRAINT fk_campaign_rule_version_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_campaign_rule_version_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_campaign_rule_version_campaign FOREIGN KEY (campaign_guideline_id) REFERENCES campaign_guidelines(campaign_guideline_id) ON DELETE CASCADE,
  CONSTRAINT fk_campaign_rule_version_guideline_campaign FOREIGN KEY (guideline_version_id,campaign_guideline_id) REFERENCES guideline_versions(guideline_version_id,campaign_guideline_id),
  CONSTRAINT fk_campaign_rule_version_batch_context FOREIGN KEY (campaign_rule_extraction_batch_id,workspace_id,project_id,guideline_version_id) REFERENCES campaign_rule_extraction_batches(campaign_rule_extraction_batch_id,workspace_id,project_id,guideline_version_id),
  CONSTRAINT fk_campaign_rule_version_parent FOREIGN KEY (parent_campaign_rule_version_id) REFERENCES campaign_rule_versions(campaign_rule_version_id),
  CONSTRAINT fk_campaign_rule_version_confirmer FOREIGN KEY (confirmed_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_campaign_rule_version_release FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id),
  CONSTRAINT ck_campaign_rule_version_hash CHECK (request_fingerprint_sha256 REGEXP '^[0-9a-f]{64}$' AND confirmation_payload_sha256 REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_campaign_rule_version_json CHECK (JSON_VALID(exact_context)),
  CONSTRAINT ck_campaign_rule_version_counts CHECK (proposal_count=accepted_count+edited_count+rejected_count AND enforceable_count=accepted_count+edited_count)
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_version_items (
  campaign_rule_version_item_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_version_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_extraction_batch_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_proposal_id BIGINT UNSIGNED NOT NULL,
  source_guideline_text_anchor_id BIGINT UNSIGNED NOT NULL,
  ordinal_no SMALLINT UNSIGNED NOT NULL,
  decision ENUM('accepted','edited','rejected') NOT NULL,
  category ENUM('Mandatory','Preferred','Avoid','Prohibited') NOT NULL,
  normalized_wording VARCHAR(500) NOT NULL,
  applicability_scope ENUM('all_clips','opening','captions','audio','visual','platform','custom') NOT NULL,
  applicability JSON NOT NULL,
  severity ENUM('critical','high','medium','low','unspecified') NOT NULL,
  predicate_key VARCHAR(48) NOT NULL,
  operator_key VARCHAR(32) NOT NULL,
  confirmed_action VARCHAR(32) NOT NULL,
  source_uncertainty ENUM('clear','uncertain','inferred') NOT NULL,
  source_evidence_kind ENUM('direct','inferred') NOT NULL,
  uncertainty_disposition ENUM('not_applicable','explicitly_accepted','resolved') NOT NULL,
  material_uncertainty BOOLEAN NOT NULL,
  user_authored BOOLEAN NOT NULL,
  is_enforceable BOOLEAN NOT NULL,
  source_supporting_quote VARCHAR(500) NULL,
  source_conflict_group VARCHAR(40) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_confirmed_rule_version_proposal (campaign_rule_version_id,campaign_rule_proposal_id),
  UNIQUE KEY uq_confirmed_rule_version_ordinal (campaign_rule_version_id,ordinal_no),
  CONSTRAINT fk_confirmed_rule_version FOREIGN KEY (campaign_rule_version_id) REFERENCES campaign_rule_versions(campaign_rule_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_confirmed_rule_source_proposal FOREIGN KEY (campaign_rule_proposal_id,campaign_rule_extraction_batch_id) REFERENCES campaign_rule_proposals(campaign_rule_proposal_id,campaign_rule_extraction_batch_id),
  CONSTRAINT fk_confirmed_rule_source_anchor FOREIGN KEY (source_guideline_text_anchor_id) REFERENCES guideline_text_anchors(guideline_text_anchor_id),
  CONSTRAINT ck_confirmed_rule_json CHECK (JSON_VALID(applicability)),
  CONSTRAINT ck_confirmed_rule_enforcement CHECK ((decision='rejected' AND is_enforceable=FALSE) OR (decision IN ('accepted','edited') AND is_enforceable=TRUE))
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_active_versions (
  campaign_guideline_id BIGINT UNSIGNED PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_version_id BIGINT UNSIGNED NULL,
  active_revision BIGINT UNSIGNED NOT NULL DEFAULT 0,
  activated_by_user_id BIGINT UNSIGNED NULL,
  activated_at DATETIME(3) NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_active_rule_context (campaign_guideline_id,workspace_id,project_id),
  CONSTRAINT fk_active_rule_campaign FOREIGN KEY (campaign_guideline_id) REFERENCES campaign_guidelines(campaign_guideline_id) ON DELETE CASCADE,
  CONSTRAINT fk_active_rule_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_active_rule_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_active_rule_version_context FOREIGN KEY (campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id),
  CONSTRAINT fk_active_rule_activator FOREIGN KEY (activated_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_confirmation_events (
  campaign_rule_confirmation_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_version_id BIGINT UNSIGNED NOT NULL,
  event_no INT UNSIGNED NOT NULL,
  event_type ENUM('confirmed','activated') NOT NULL,
  actor_type ENUM('user','system') NOT NULL,
  actor_user_id BIGINT UNSIGNED NULL,
  event_data JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_campaign_rule_confirmation_event (campaign_rule_version_id,event_no),
  CONSTRAINT fk_campaign_rule_event_version FOREIGN KEY (campaign_rule_version_id) REFERENCES campaign_rule_versions(campaign_rule_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_campaign_rule_event_actor FOREIGN KEY (actor_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_campaign_rule_event_json CHECK (JSON_VALID(event_data))
) ENGINE=InnoDB;

ALTER TABLE processing_jobs
  ADD COLUMN campaign_rule_version_id BIGINT UNSIGNED NULL AFTER guideline_version_id,
  ADD INDEX ix_job_campaign_rule_version (campaign_rule_version_id),
  ADD CONSTRAINT fk_job_campaign_rule_version FOREIGN KEY (campaign_rule_version_id,project_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,project_id);

ALTER TABLE generation_runs
  ADD COLUMN campaign_rule_version_id BIGINT UNSIGNED NULL AFTER processing_job_id,
  ADD INDEX ix_generation_campaign_rule_version (campaign_rule_version_id),
  ADD CONSTRAINT fk_generation_campaign_rule_version FOREIGN KEY (campaign_rule_version_id,project_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,project_id);

ALTER TABLE generation_setting_snapshots
  ADD COLUMN campaign_rule_version_id BIGINT UNSIGNED NULL AFTER generation_run_id,
  ADD CONSTRAINT fk_generation_settings_campaign_rule_version FOREIGN KEY (campaign_rule_version_id) REFERENCES campaign_rule_versions(campaign_rule_version_id);

DROP TRIGGER IF EXISTS trg_campaign_rule_versions_immutable;
CREATE TRIGGER trg_campaign_rule_versions_immutable BEFORE UPDATE ON campaign_rule_versions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_versions are immutable';
DROP TRIGGER IF EXISTS trg_campaign_rule_version_items_immutable;
CREATE TRIGGER trg_campaign_rule_version_items_immutable BEFORE UPDATE ON campaign_rule_version_items
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_version_items are immutable';
DROP TRIGGER IF EXISTS trg_campaign_rule_confirmation_events_immutable;
CREATE TRIGGER trg_campaign_rule_confirmation_events_immutable BEFORE UPDATE ON campaign_rule_confirmation_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_confirmation_events are immutable';
DROP TRIGGER IF EXISTS trg_campaign_rule_versions_no_delete;
CREATE TRIGGER trg_campaign_rule_versions_no_delete BEFORE DELETE ON campaign_rule_versions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_versions cannot be deleted';
DROP TRIGGER IF EXISTS trg_campaign_rule_version_items_no_delete;
CREATE TRIGGER trg_campaign_rule_version_items_no_delete BEFORE DELETE ON campaign_rule_version_items
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_version_items cannot be deleted';
DROP TRIGGER IF EXISTS trg_campaign_rule_confirmation_events_no_delete;
CREATE TRIGGER trg_campaign_rule_confirmation_events_no_delete BEFORE DELETE ON campaign_rule_confirmation_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_confirmation_events cannot be deleted';
