-- F04 Campaign Guideline Center plus only its F37/F58 context/recovery support.
SET NAMES utf8mb4;
SET time_zone = '+00:00';

INSERT INTO asset_kinds(kind_key,display_name) VALUES('guideline_document','Guideline document')
ON DUPLICATE KEY UPDATE display_name=VALUES(display_name);
INSERT INTO asset_roles(role_key,display_name) VALUES('guideline_source','Guideline source')
ON DUPLICATE KEY UPDATE display_name=VALUES(display_name);
INSERT INTO job_types(type_key,display_name) VALUES('guideline_extract','Extract guideline text')
ON DUPLICATE KEY UPDATE display_name=VALUES(display_name);

CREATE TABLE campaign_guidelines (
  campaign_guideline_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL UNIQUE,
  current_guideline_version_id BIGINT UNSIGNED NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_campaign_guideline_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE guideline_versions (
  guideline_version_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  campaign_guideline_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  version_no INT UNSIGNED NOT NULL,
  source_kind ENUM('file','pasted_text') NOT NULL,
  original_media_asset_id BIGINT UNSIGNED NULL,
  original_filename VARCHAR(255) NOT NULL,
  document_type ENUM('pdf','docx','txt','md','pasted_text') NOT NULL,
  mime_type VARCHAR(127) NOT NULL,
  byte_size BIGINT UNSIGNED NOT NULL,
  source_sha256 CHAR(64) NOT NULL,
  pasted_source_text LONGTEXT NULL,
  extracted_text LONGTEXT NULL,
  extracted_sha256 CHAR(64) NULL,
  parser_version VARCHAR(48) NOT NULL DEFAULT 'guideline-parser.v1',
  content_trust ENUM('untrusted') NOT NULL DEFAULT 'untrusted',
  status ENUM('queued','processing','draft','current','failed') NOT NULL DEFAULT 'queued',
  uploaded_by_user_id BIGINT UNSIGNED NOT NULL,
  uploaded_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  processing_started_at DATETIME(3) NULL,
  processing_completed_at DATETIME(3) NULL,
  selected_by_user_id BIGINT UNSIGNED NULL,
  selected_at DATETIME(3) NULL,
  error_code VARCHAR(80) NULL,
  error_message VARCHAR(1000) NULL,
  UNIQUE KEY uq_guideline_version_no (campaign_guideline_id,version_no),
  UNIQUE KEY uq_guideline_version_campaign (guideline_version_id,campaign_guideline_id),
  UNIQUE KEY uq_guideline_version_project (guideline_version_id,project_id),
  CONSTRAINT fk_guideline_version_center FOREIGN KEY (campaign_guideline_id) REFERENCES campaign_guidelines(campaign_guideline_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_version_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_version_asset FOREIGN KEY (original_media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE RESTRICT,
  CONSTRAINT fk_guideline_version_uploader FOREIGN KEY (uploaded_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_guideline_version_selector FOREIGN KEY (selected_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_guideline_source_payload CHECK ((source_kind='file' AND original_media_asset_id IS NOT NULL AND pasted_source_text IS NULL) OR (source_kind='pasted_text' AND original_media_asset_id IS NULL AND pasted_source_text IS NOT NULL))
) ENGINE=InnoDB;

ALTER TABLE campaign_guidelines
  ADD UNIQUE KEY uq_campaign_current_version (current_guideline_version_id,campaign_guideline_id),
  ADD CONSTRAINT fk_campaign_current_version FOREIGN KEY (current_guideline_version_id,campaign_guideline_id) REFERENCES guideline_versions(guideline_version_id,campaign_guideline_id) ON DELETE RESTRICT;

ALTER TABLE processing_jobs
  ADD COLUMN guideline_version_id BIGINT UNSIGNED NULL AFTER video_id,
  ADD COLUMN lease_token CHAR(64) NULL AFTER attempts,
  ADD COLUMN lease_expires_at DATETIME(3) NULL AFTER lease_token,
  ADD COLUMN heartbeat_at DATETIME(3) NULL AFTER lease_expires_at,
  ADD COLUMN max_attempts TINYINT UNSIGNED NOT NULL DEFAULT 3 AFTER heartbeat_at,
  ADD CONSTRAINT fk_job_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  ADD INDEX ix_job_guideline_status (guideline_version_id,job_status_id,queued_at),
  ADD INDEX ix_job_document_lease (job_status_id,lease_expires_at,attempts);

CREATE TABLE guideline_ingest_requests (
  guideline_ingest_request_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  source_kind ENUM('file','pasted_text') NOT NULL,
  source_sha256 CHAR(64) NOT NULL,
  original_media_asset_id BIGINT UNSIGNED NULL,
  guideline_version_id BIGINT UNSIGNED NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  status ENUM('processing','completed','failed') NOT NULL DEFAULT 'processing',
  error_code VARCHAR(80) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_guideline_ingest_request (requested_by_user_id,request_id),
  CONSTRAINT fk_guideline_ingest_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_guideline_ingest_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_ingest_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_ingest_asset FOREIGN KEY (original_media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE SET NULL,
  CONSTRAINT fk_guideline_ingest_version FOREIGN KEY (guideline_version_id) REFERENCES guideline_versions(guideline_version_id) ON DELETE SET NULL,
  CONSTRAINT fk_guideline_ingest_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL
) ENGINE=InnoDB;
