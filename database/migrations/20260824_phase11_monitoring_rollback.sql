-- F48 Monitoring, Versioning, and Rollback. MySQL/MariaDB 10.4 compatible.
CREATE TABLE release_components (
  release_component_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  component_key VARCHAR(96) NOT NULL UNIQUE,
  component_type ENUM('model','prompt','schema','policy','guideline','creative_library','renderer','dependency','hardware','dataset','configuration') NOT NULL,
  display_name VARCHAR(160) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB;

CREATE TABLE release_component_versions (
  release_component_version_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  release_component_id BIGINT UNSIGNED NOT NULL,
  version_label VARCHAR(160) NOT NULL,
  availability ENUM('recorded','unavailable','not_applicable') NOT NULL,
  checksum_sha256 CHAR(64) NULL,
  unavailable_reason VARCHAR(500) NULL,
  version_metadata JSON NOT NULL,
  status ENUM('registered','approved','retired') NOT NULL DEFAULT 'registered',
  rollback_component_version_id BIGINT UNSIGNED NULL,
  created_by_user_id BIGINT UNSIGNED NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_release_component_version (release_component_id,version_label),
  UNIQUE KEY uq_release_component_version_identity (release_component_version_id,release_component_id),
  CONSTRAINT fk_release_version_component FOREIGN KEY (release_component_id) REFERENCES release_components(release_component_id),
  CONSTRAINT fk_release_version_rollback FOREIGN KEY (rollback_component_version_id) REFERENCES release_component_versions(release_component_version_id),
  CONSTRAINT fk_release_version_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_release_version_checksum CHECK (checksum_sha256 IS NULL OR checksum_sha256 REGEXP '^[0-9a-f]{64}$'),
  CONSTRAINT ck_release_version_availability CHECK ((availability='recorded' AND unavailable_reason IS NULL) OR (availability<>'recorded' AND unavailable_reason IS NOT NULL)),
  CONSTRAINT ck_release_version_metadata CHECK (JSON_VALID(version_metadata))
) ENGINE=InnoDB;

CREATE TABLE release_bundles (
  release_bundle_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  version_label VARCHAR(160) NOT NULL,
  manifest_schema_version VARCHAR(48) NOT NULL DEFAULT 'release-manifest.v1',
  manifest JSON NOT NULL,
  manifest_checksum CHAR(64) NOT NULL,
  status ENUM('registered','approved','retired') NOT NULL DEFAULT 'registered',
  rollback_release_bundle_id BIGINT UNSIGNED NULL,
  created_by_user_id BIGINT UNSIGNED NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_release_bundle_label (workspace_id,version_label),
  UNIQUE KEY uq_release_bundle_identity (release_bundle_id,workspace_id),
  CONSTRAINT fk_release_bundle_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_release_bundle_rollback FOREIGN KEY (rollback_release_bundle_id) REFERENCES release_bundles(release_bundle_id),
  CONSTRAINT fk_release_bundle_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_release_bundle_manifest CHECK (JSON_VALID(manifest) AND manifest_checksum REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE release_bundle_components (
  release_bundle_id BIGINT UNSIGNED NOT NULL,
  slot_key VARCHAR(48) NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  release_component_version_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (release_bundle_id,slot_key,sequence_no),
  UNIQUE KEY uq_release_bundle_component (release_bundle_id,release_component_version_id),
  CONSTRAINT fk_release_bundle_component_bundle FOREIGN KEY (release_bundle_id) REFERENCES release_bundles(release_bundle_id) ON DELETE CASCADE,
  CONSTRAINT fk_release_bundle_component_version FOREIGN KEY (release_component_version_id) REFERENCES release_component_versions(release_component_version_id)
) ENGINE=InnoDB;

CREATE TABLE workspace_release_pointers (
  workspace_id BIGINT UNSIGNED PRIMARY KEY,
  current_release_bundle_id BIGINT UNSIGNED NOT NULL,
  previous_release_bundle_id BIGINT UNSIGNED NULL,
  state ENUM('active','paused') NOT NULL DEFAULT 'active',
  lock_version BIGINT UNSIGNED NOT NULL DEFAULT 1,
  updated_by_user_id BIGINT UNSIGNED NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_release_pointer_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_release_pointer_current FOREIGN KEY (current_release_bundle_id,workspace_id) REFERENCES release_bundles(release_bundle_id,workspace_id),
  CONSTRAINT fk_release_pointer_previous FOREIGN KEY (previous_release_bundle_id,workspace_id) REFERENCES release_bundles(release_bundle_id,workspace_id),
  CONSTRAINT fk_release_pointer_user FOREIGN KEY (updated_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE release_snapshots (
  release_snapshot_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  release_bundle_id BIGINT UNSIGNED NOT NULL,
  pointer_lock_version BIGINT UNSIGNED NOT NULL,
  manifest_schema_version VARCHAR(48) NOT NULL,
  exact_manifest JSON NOT NULL,
  manifest_checksum CHAR(64) NOT NULL,
  context_schema_version VARCHAR(48) NOT NULL DEFAULT 'context-envelope.v1',
  project_id BIGINT UNSIGNED NULL,
  video_id BIGINT UNSIGNED NULL,
  guideline_version_id BIGINT UNSIGNED NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  operation_key VARCHAR(80) NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_release_snapshot_request (workspace_id,created_by_user_id,operation_key,request_id),
  UNIQUE KEY uq_release_snapshot_context (release_snapshot_id,workspace_id),
  CONSTRAINT fk_release_snapshot_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_release_snapshot_bundle FOREIGN KEY (release_bundle_id,workspace_id) REFERENCES release_bundles(release_bundle_id,workspace_id),
  CONSTRAINT fk_release_snapshot_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE SET NULL,
  CONSTRAINT fk_release_snapshot_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_release_snapshot_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  CONSTRAINT fk_release_snapshot_user FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_release_snapshot_manifest CHECK (JSON_VALID(exact_manifest) AND manifest_checksum REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE release_audit_events (
  release_audit_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  actor_user_id BIGINT UNSIGNED NOT NULL,
  action_key ENUM('bootstrap','promote','pause','rollback','recover') NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  before_release_bundle_id BIGINT UNSIGNED NULL,
  after_release_bundle_id BIGINT UNSIGNED NULL,
  before_state ENUM('active','paused') NULL,
  after_state ENUM('active','paused') NOT NULL,
  pointer_lock_version BIGINT UNSIGNED NOT NULL,
  reason VARCHAR(500) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_release_audit_request (workspace_id,actor_user_id,action_key,request_id),
  CONSTRAINT fk_release_audit_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_release_audit_actor FOREIGN KEY (actor_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_release_audit_before FOREIGN KEY (before_release_bundle_id) REFERENCES release_bundles(release_bundle_id),
  CONSTRAINT fk_release_audit_after FOREIGN KEY (after_release_bundle_id) REFERENCES release_bundles(release_bundle_id)
) ENGINE=InnoDB;

CREATE TABLE telemetry_events (
  telemetry_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  event_schema_version VARCHAR(48) NOT NULL DEFAULT 'telemetry-event.v1',
  workspace_id BIGINT UNSIGNED NOT NULL,
  release_snapshot_id BIGINT UNSIGNED NULL,
  project_id BIGINT UNSIGNED NULL,
  video_id BIGINT UNSIGNED NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  generation_run_id BIGINT UNSIGNED NULL,
  edit_version_id BIGINT UNSIGNED NULL,
  render_job_id BIGINT UNSIGNED NULL,
  operation_key VARCHAR(80) NOT NULL,
  event_key VARCHAR(80) NOT NULL,
  outcome ENUM('success','failure','cancelled','info') NOT NULL,
  input_key_hash CHAR(64) NOT NULL,
  error_code VARCHAR(80) NULL,
  duration_ms BIGINT UNSIGNED NULL,
  safe_dimensions JSON NOT NULL,
  retention_expires_at DATETIME(3) NOT NULL,
  occurred_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  INDEX ix_telemetry_alert_window (workspace_id,operation_key,event_key,occurred_at,outcome),
  INDEX ix_telemetry_retention (retention_expires_at),
  CONSTRAINT fk_telemetry_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_telemetry_snapshot FOREIGN KEY (release_snapshot_id,workspace_id) REFERENCES release_snapshots(release_snapshot_id,workspace_id),
  CONSTRAINT fk_telemetry_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE SET NULL,
  CONSTRAINT fk_telemetry_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_telemetry_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL,
  CONSTRAINT fk_telemetry_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id) ON DELETE SET NULL,
  CONSTRAINT fk_telemetry_edit FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE SET NULL,
  CONSTRAINT fk_telemetry_render FOREIGN KEY (render_job_id) REFERENCES render_jobs(render_job_id) ON DELETE SET NULL,
  CONSTRAINT ck_telemetry_dimensions CHECK (JSON_VALID(safe_dimensions) AND input_key_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB;

CREATE TABLE monitoring_alert_rules (
  monitoring_alert_rule_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  rule_key VARCHAR(80) NOT NULL,
  rule_version VARCHAR(48) NOT NULL DEFAULT 'alert-rule.v1',
  operation_key VARCHAR(80) NOT NULL,
  event_key VARCHAR(80) NOT NULL,
  window_minutes SMALLINT UNSIGNED NOT NULL,
  minimum_events SMALLINT UNSIGNED NOT NULL,
  minimum_distinct_inputs SMALLINT UNSIGNED NOT NULL,
  failure_rate_threshold DECIMAL(6,5) NOT NULL,
  enabled BOOLEAN NOT NULL DEFAULT TRUE,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_monitoring_rule (workspace_id,rule_key,rule_version),
  CONSTRAINT fk_monitoring_rule_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_monitoring_rule_user FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_monitoring_rule_thresholds CHECK (window_minutes BETWEEN 1 AND 1440 AND minimum_events BETWEEN 1 AND 10000 AND minimum_distinct_inputs BETWEEN 1 AND minimum_events AND failure_rate_threshold > 0 AND failure_rate_threshold <= 1)
) ENGINE=InnoDB;

CREATE TABLE monitoring_alerts (
  monitoring_alert_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  monitoring_alert_rule_id BIGINT UNSIGNED NOT NULL,
  workspace_id BIGINT UNSIGNED NOT NULL,
  release_bundle_id BIGINT UNSIGNED NULL,
  classification ENUM('isolated','systemic') NOT NULL,
  status ENUM('open','acknowledged','resolved') NOT NULL DEFAULT 'open',
  event_count INT UNSIGNED NOT NULL,
  failure_count INT UNSIGNED NOT NULL,
  distinct_input_count INT UNSIGNED NOT NULL,
  failure_rate DECIMAL(6,5) NOT NULL,
  window_started_at DATETIME(3) NOT NULL,
  window_ended_at DATETIME(3) NOT NULL,
  evidence JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_monitoring_alert_rule FOREIGN KEY (monitoring_alert_rule_id) REFERENCES monitoring_alert_rules(monitoring_alert_rule_id),
  CONSTRAINT fk_monitoring_alert_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_monitoring_alert_release FOREIGN KEY (release_bundle_id) REFERENCES release_bundles(release_bundle_id),
  CONSTRAINT ck_monitoring_alert_evidence CHECK (JSON_VALID(evidence) AND failure_count <= event_count AND failure_rate >= 0 AND failure_rate <= 1)
) ENGINE=InnoDB;

ALTER TABLE processing_jobs ADD COLUMN release_snapshot_id BIGINT UNSIGNED NULL AFTER guideline_version_id,
  ADD CONSTRAINT fk_job_release_snapshot FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id);
ALTER TABLE generation_runs ADD COLUMN release_snapshot_id BIGINT UNSIGNED NULL AFTER processing_job_id,
  ADD CONSTRAINT fk_generation_release_snapshot FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id);
ALTER TABLE edit_versions ADD COLUMN release_snapshot_id BIGINT UNSIGNED NULL AFTER processing_job_id,
  ADD CONSTRAINT fk_edit_version_release_snapshot FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id);
ALTER TABLE render_jobs ADD COLUMN release_snapshot_id BIGINT UNSIGNED NULL AFTER processing_job_id,
  ADD CONSTRAINT fk_render_release_snapshot FOREIGN KEY (release_snapshot_id) REFERENCES release_snapshots(release_snapshot_id);

CREATE TRIGGER trg_release_component_versions_immutable BEFORE UPDATE ON release_component_versions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_component_versions are immutable';
CREATE TRIGGER trg_release_bundles_immutable BEFORE UPDATE ON release_bundles
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_bundles are immutable';
CREATE TRIGGER trg_release_snapshots_immutable BEFORE UPDATE ON release_snapshots
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_snapshots are immutable';
CREATE TRIGGER trg_release_audit_events_immutable BEFORE UPDATE ON release_audit_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_audit_events are immutable';
