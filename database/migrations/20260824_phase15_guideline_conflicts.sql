-- F07: deterministic D022 conflict detection, immutable resolution lineage, and explicit revalidation.
USE clip_saas;

ALTER TABLE campaign_rule_version_items
  ADD COLUMN scope_level ENUM('project','platform','video','clip') NOT NULL DEFAULT 'project' AFTER applicability_scope,
  ADD COLUMN scope_target VARCHAR(160) NULL AFTER scope_level,
  ADD COLUMN governed_subject VARCHAR(80) NOT NULL DEFAULT 'content' AFTER scope_target,
  ADD COLUMN constraint_kind ENUM('text','boolean','numeric','duration') NOT NULL DEFAULT 'text' AFTER governed_subject,
  ADD COLUMN constraint_payload JSON NULL AFTER constraint_kind,
  ADD INDEX ix_confirmed_rule_scope (campaign_rule_version_id,scope_level,scope_target,governed_subject);

ALTER TABLE campaign_rule_confirmation_events
  MODIFY event_type ENUM('confirmed','conflicts_detected','resolved','activated') NOT NULL;

CREATE TABLE campaign_rule_conflict_scans (
  campaign_rule_conflict_scan_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  campaign_guideline_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_version_id BIGINT UNSIGNED NOT NULL,
  scanned_by_user_id BIGINT UNSIGNED NOT NULL,
  policy_version VARCHAR(80) NOT NULL DEFAULT 'campaign-rule-scope-precedence.d022.v1',
  context_checksum CHAR(64) NOT NULL,
  item_checksum CHAR(64) NOT NULL,
  exact_context JSON NOT NULL,
  duplicate_count SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  advisory_count SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  blocking_count SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_conflict_scan (campaign_rule_version_id,policy_version,context_checksum,item_checksum),
  UNIQUE KEY uq_rule_conflict_scan_context (campaign_rule_conflict_scan_id,workspace_id,project_id,campaign_guideline_id,campaign_rule_version_id),
  CONSTRAINT fk_rule_conflict_scan_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_rule_conflict_scan_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_conflict_scan_guideline FOREIGN KEY (guideline_version_id,campaign_guideline_id) REFERENCES guideline_versions(guideline_version_id,campaign_guideline_id),
  CONSTRAINT fk_rule_conflict_scan_version FOREIGN KEY (campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id),
  CONSTRAINT fk_rule_conflict_scan_user FOREIGN KEY (scanned_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_rule_conflict_scan_hashes CHECK (context_checksum REGEXP '^[0-9a-f]{64}$' AND item_checksum REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_rule_conflict_scan_context_json CHECK (JSON_VALID(exact_context))
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_conflicts (
  campaign_rule_conflict_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_conflict_scan_id BIGINT UNSIGNED NOT NULL,
  conflict_type ENUM('exact_duplicate','mutually_exclusive','mandatory_prohibited','numeric_constraint','duration_constraint','scope_override','scope_conflict','version_change') NOT NULL,
  severity ENUM('blocking','advisory') NOT NULL,
  resolution_state ENUM('unresolved','policy_resolved','advisory') NOT NULL,
  left_item_id BIGINT UNSIGNED NOT NULL,
  right_item_id BIGINT UNSIGNED NOT NULL,
  winning_item_id BIGINT UNSIGNED NULL,
  governed_subject VARCHAR(80) NOT NULL,
  conflict_fingerprint CHAR(64) NOT NULL,
  scope_evidence JSON NOT NULL,
  details JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_conflict_fingerprint (campaign_rule_conflict_scan_id,conflict_fingerprint),
  CONSTRAINT fk_rule_conflict_scan FOREIGN KEY (campaign_rule_conflict_scan_id) REFERENCES campaign_rule_conflict_scans(campaign_rule_conflict_scan_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_conflict_left FOREIGN KEY (left_item_id) REFERENCES campaign_rule_version_items(campaign_rule_version_item_id),
  CONSTRAINT fk_rule_conflict_right FOREIGN KEY (right_item_id) REFERENCES campaign_rule_version_items(campaign_rule_version_item_id),
  CONSTRAINT fk_rule_conflict_winner FOREIGN KEY (winning_item_id) REFERENCES campaign_rule_version_items(campaign_rule_version_item_id),
  CONSTRAINT ck_rule_conflict_hash CHECK (conflict_fingerprint REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_rule_conflict_json CHECK (JSON_VALID(scope_evidence) AND JSON_VALID(details))
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_resolutions (
  campaign_rule_resolution_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  campaign_guideline_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  parent_campaign_rule_version_id BIGINT UNSIGNED NOT NULL,
  child_campaign_rule_version_id BIGINT UNSIGNED NOT NULL,
  resolved_by_user_id BIGINT UNSIGNED NOT NULL,
  resolver_role_key VARCHAR(32) NOT NULL,
  resolution_request_id VARCHAR(64) NOT NULL,
  request_fingerprint_sha256 CHAR(64) NOT NULL,
  expected_active_version_id BIGINT UNSIGNED NULL,
  expected_active_revision BIGINT UNSIGNED NOT NULL,
  reason VARCHAR(500) NOT NULL,
  decisions JSON NOT NULL,
  exact_context JSON NOT NULL,
  policy_version VARCHAR(80) NOT NULL DEFAULT 'campaign-rule-scope-precedence.d022.v1',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_resolution_request (workspace_id,resolved_by_user_id,resolution_request_id),
  UNIQUE KEY uq_rule_resolution_child (child_campaign_rule_version_id),
  CONSTRAINT fk_rule_resolution_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_rule_resolution_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_resolution_guideline FOREIGN KEY (guideline_version_id,campaign_guideline_id) REFERENCES guideline_versions(guideline_version_id,campaign_guideline_id),
  CONSTRAINT fk_rule_resolution_parent FOREIGN KEY (parent_campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id),
  CONSTRAINT fk_rule_resolution_child FOREIGN KEY (child_campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id),
  CONSTRAINT fk_rule_resolution_user FOREIGN KEY (resolved_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_rule_resolution_hash CHECK (request_fingerprint_sha256 REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_rule_resolution_json CHECK (JSON_VALID(decisions) AND JSON_VALID(exact_context))
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_resolution_items (
  campaign_rule_resolution_item_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_rule_resolution_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_conflict_id BIGINT UNSIGNED NOT NULL,
  decision ENUM('choose_left','choose_right','reject_left','reject_right','edit_left','edit_right') NOT NULL,
  retained_item_id BIGINT UNSIGNED NULL,
  superseded_item_id BIGINT UNSIGNED NULL,
  previous_values JSON NOT NULL,
  final_values JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_resolution_conflict (campaign_rule_resolution_id,campaign_rule_conflict_id),
  CONSTRAINT fk_rule_resolution_item_resolution FOREIGN KEY (campaign_rule_resolution_id) REFERENCES campaign_rule_resolutions(campaign_rule_resolution_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_resolution_item_conflict FOREIGN KEY (campaign_rule_conflict_id) REFERENCES campaign_rule_conflicts(campaign_rule_conflict_id),
  CONSTRAINT fk_rule_resolution_item_retained FOREIGN KEY (retained_item_id) REFERENCES campaign_rule_version_items(campaign_rule_version_item_id),
  CONSTRAINT fk_rule_resolution_item_superseded FOREIGN KEY (superseded_item_id) REFERENCES campaign_rule_version_items(campaign_rule_version_item_id),
  CONSTRAINT ck_rule_resolution_item_json CHECK (JSON_VALID(previous_values) AND JSON_VALID(final_values))
) ENGINE=InnoDB;

CREATE TABLE campaign_rule_compliance_results (
  campaign_rule_compliance_result_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  campaign_guideline_id BIGINT UNSIGNED NOT NULL,
  guideline_version_id BIGINT UNSIGNED NOT NULL,
  campaign_rule_version_id BIGINT UNSIGNED NOT NULL,
  original_campaign_rule_version_id BIGINT UNSIGNED NULL,
  generation_run_id BIGINT UNSIGNED NULL,
  clip_candidate_id BIGINT UNSIGNED NULL,
  edit_version_id BIGINT UNSIGNED NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  revalidation_request_id VARCHAR(64) NOT NULL,
  request_fingerprint_sha256 CHAR(64) NOT NULL,
  status ENUM('pass','fail','needs_review') NOT NULL DEFAULT 'needs_review',
  checker_version VARCHAR(80) NOT NULL DEFAULT 'f07-lineage-revalidation.v1',
  policy_version VARCHAR(80) NOT NULL DEFAULT 'campaign-rule-scope-precedence.d022.v1',
  result_data JSON NOT NULL,
  exact_context JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_rule_revalidation_request (workspace_id,requested_by_user_id,revalidation_request_id),
  CONSTRAINT fk_rule_compliance_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_rule_compliance_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_rule_compliance_guideline FOREIGN KEY (guideline_version_id,campaign_guideline_id) REFERENCES guideline_versions(guideline_version_id,campaign_guideline_id),
  CONSTRAINT fk_rule_compliance_version FOREIGN KEY (campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id) REFERENCES campaign_rule_versions(campaign_rule_version_id,workspace_id,project_id,campaign_guideline_id),
  CONSTRAINT fk_rule_compliance_original_version FOREIGN KEY (original_campaign_rule_version_id) REFERENCES campaign_rule_versions(campaign_rule_version_id),
  CONSTRAINT fk_rule_compliance_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id),
  CONSTRAINT fk_rule_compliance_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id),
  CONSTRAINT fk_rule_compliance_edit_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id),
  CONSTRAINT fk_rule_compliance_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_rule_compliance_hash CHECK (request_fingerprint_sha256 REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_rule_compliance_json CHECK (JSON_VALID(result_data) AND JSON_VALID(exact_context)),
  CONSTRAINT ck_rule_compliance_target CHECK (generation_run_id IS NOT NULL OR clip_candidate_id IS NOT NULL OR edit_version_id IS NOT NULL)
) ENGINE=InnoDB;

DROP TRIGGER IF EXISTS trg_rule_conflict_scans_immutable;
CREATE TRIGGER trg_rule_conflict_scans_immutable BEFORE UPDATE ON campaign_rule_conflict_scans FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_conflict_scans are immutable';
DROP TRIGGER IF EXISTS trg_rule_conflict_scans_no_delete;
CREATE TRIGGER trg_rule_conflict_scans_no_delete BEFORE DELETE ON campaign_rule_conflict_scans FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_conflict_scans cannot be deleted';
DROP TRIGGER IF EXISTS trg_rule_conflicts_immutable;
CREATE TRIGGER trg_rule_conflicts_immutable BEFORE UPDATE ON campaign_rule_conflicts FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_conflicts are immutable';
DROP TRIGGER IF EXISTS trg_rule_conflicts_no_delete;
CREATE TRIGGER trg_rule_conflicts_no_delete BEFORE DELETE ON campaign_rule_conflicts FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_conflicts cannot be deleted';
DROP TRIGGER IF EXISTS trg_rule_resolutions_immutable;
CREATE TRIGGER trg_rule_resolutions_immutable BEFORE UPDATE ON campaign_rule_resolutions FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_resolutions are immutable';
DROP TRIGGER IF EXISTS trg_rule_resolutions_no_delete;
CREATE TRIGGER trg_rule_resolutions_no_delete BEFORE DELETE ON campaign_rule_resolutions FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_resolutions cannot be deleted';
DROP TRIGGER IF EXISTS trg_rule_resolution_items_immutable;
CREATE TRIGGER trg_rule_resolution_items_immutable BEFORE UPDATE ON campaign_rule_resolution_items FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_resolution_items are immutable';
DROP TRIGGER IF EXISTS trg_rule_resolution_items_no_delete;
CREATE TRIGGER trg_rule_resolution_items_no_delete BEFORE DELETE ON campaign_rule_resolution_items FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_resolution_items cannot be deleted';
DROP TRIGGER IF EXISTS trg_rule_compliance_immutable;
CREATE TRIGGER trg_rule_compliance_immutable BEFORE UPDATE ON campaign_rule_compliance_results FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_compliance_results are immutable';
DROP TRIGGER IF EXISTS trg_rule_compliance_no_delete;
CREATE TRIGGER trg_rule_compliance_no_delete BEFORE DELETE ON campaign_rule_compliance_results FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='campaign_rule_compliance_results cannot be deleted';
