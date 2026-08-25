-- takeclipps portable MySQL 8 / MariaDB 10.4 schema
-- Normalized product, AI pipeline, feedback, and training-loop storage.

SET NAMES utf8mb4;
SET time_zone = '+00:00';

CREATE DATABASE IF NOT EXISTS clip_saas
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE clip_saas;

CREATE TABLE roles (
  role_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_key VARCHAR(32) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE users (
  user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(254) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NULL,
  display_name VARCHAR(120) NOT NULL,
  avatar_url VARCHAR(1024) NULL,
  locale VARCHAR(16) NOT NULL DEFAULT 'en',
  timezone VARCHAR(64) NOT NULL DEFAULT 'UTC',
  email_verified_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  deleted_at DATETIME(3) NULL
) ENGINE=InnoDB;

CREATE TABLE user_settings (
  user_id BIGINT UNSIGNED PRIMARY KEY,
  theme ENUM('system','dark','light') NOT NULL DEFAULT 'dark',
  reduced_motion BOOLEAN NOT NULL DEFAULT FALSE,
  high_contrast BOOLEAN NOT NULL DEFAULT FALSE,
  captions_default_on BOOLEAN NOT NULL DEFAULT TRUE,
  notification_email BOOLEAN NOT NULL DEFAULT TRUE,
  notification_push BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_user_settings_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE oauth_accounts (
  oauth_account_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  provider_key VARCHAR(40) NOT NULL,
  provider_subject VARCHAR(191) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_oauth_provider_subject (provider_key, provider_subject),
  CONSTRAINT fk_oauth_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE user_sessions (
  session_id CHAR(64) PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  expires_at DATETIME(3) NOT NULL,
  last_seen_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_session_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  INDEX ix_session_expiry (expires_at)
) ENGINE=InnoDB;

CREATE TABLE workspaces (
  workspace_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  slug VARCHAR(120) NOT NULL UNIQUE,
  owner_user_id BIGINT UNSIGNED NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_workspace_owner FOREIGN KEY (owner_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE workspace_members (
  workspace_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  role_id SMALLINT UNSIGNED NOT NULL,
  joined_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (workspace_id, user_id),
  CONSTRAINT fk_member_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_member_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_member_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
) ENGINE=InnoDB;

CREATE TABLE project_statuses (
  project_status_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  status_key VARCHAR(32) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE folders (
  folder_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  parent_folder_id BIGINT UNSIGNED NULL,
  name VARCHAR(120) NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_folder_parent_name (workspace_id, parent_folder_id, name),
  CONSTRAINT fk_folder_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_folder_parent FOREIGN KEY (parent_folder_id) REFERENCES folders(folder_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE projects (
  project_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  folder_id BIGINT UNSIGNED NULL,
  project_status_id SMALLINT UNSIGNED NOT NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  create_request_id VARCHAR(64) NULL,
  name VARCHAR(160) NOT NULL,
  objective VARCHAR(255) NULL,
  target_platform VARCHAR(40) NULL,
  videos_revision BIGINT UNSIGNED NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  archived_at DATETIME(3) NULL,
  CONSTRAINT fk_project_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_project_folder FOREIGN KEY (folder_id) REFERENCES folders(folder_id) ON DELETE SET NULL,
  CONSTRAINT fk_project_status FOREIGN KEY (project_status_id) REFERENCES project_statuses(project_status_id),
  CONSTRAINT fk_project_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  UNIQUE KEY uq_project_create_request (created_by_user_id, create_request_id),
  INDEX ix_project_workspace_updated (workspace_id, updated_at)
) ENGINE=InnoDB;

CREATE TABLE tags (
  tag_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(64) NOT NULL,
  color_hex CHAR(7) NULL,
  UNIQUE KEY uq_workspace_tag (workspace_id, name),
  CONSTRAINT fk_tag_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE project_tags (
  project_id BIGINT UNSIGNED NOT NULL,
  tag_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (project_id, tag_id),
  CONSTRAINT fk_project_tag_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_project_tag_tag FOREIGN KEY (tag_id) REFERENCES tags(tag_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE asset_kinds (
  asset_kind_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  kind_key VARCHAR(32) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE media_assets (
  media_asset_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  asset_kind_id SMALLINT UNSIGNED NOT NULL,
  uploaded_by_user_id BIGINT UNSIGNED NOT NULL,
  original_filename VARCHAR(255) NOT NULL,
  storage_key VARCHAR(768) NOT NULL UNIQUE,
  mime_type VARCHAR(127) NOT NULL,
  byte_size BIGINT UNSIGNED NOT NULL,
  sha256 CHAR(64) NOT NULL,
  duration_ms BIGINT UNSIGNED NULL,
  width_px INT UNSIGNED NULL,
  height_px INT UNSIGNED NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  deleted_at DATETIME(3) NULL,
  CONSTRAINT fk_asset_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_asset_kind FOREIGN KEY (asset_kind_id) REFERENCES asset_kinds(asset_kind_id),
  CONSTRAINT fk_asset_uploader FOREIGN KEY (uploaded_by_user_id) REFERENCES users(user_id),
  INDEX ix_asset_hash (workspace_id, sha256)
) ENGINE=InnoDB;

CREATE TABLE asset_roles (
  asset_role_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_key VARCHAR(32) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE project_assets (
  project_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  asset_role_id SMALLINT UNSIGNED NOT NULL,
  sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (project_id, media_asset_id, asset_role_id),
  CONSTRAINT fk_project_asset_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_project_asset_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE CASCADE,
  CONSTRAINT fk_project_asset_role FOREIGN KEY (asset_role_id) REFERENCES asset_roles(asset_role_id)
) ENGINE=InnoDB;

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

CREATE TABLE project_videos (
  video_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(160) NOT NULL,
  sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  clip_count_mode ENUM('fixed','ai') NOT NULL DEFAULT 'fixed',
  requested_clip_count TINYINT UNSIGNED NOT NULL DEFAULT 3,
  status ENUM('uploaded','analyzing','ready','failed','archived') NOT NULL DEFAULT 'uploaded',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  archived_at DATETIME(3) NULL,
  UNIQUE KEY uq_project_video_asset (project_id, media_asset_id),
  UNIQUE KEY uq_video_project (video_id, project_id),
  INDEX ix_project_video_order (project_id, archived_at, sort_order, video_id),
  CONSTRAINT fk_project_video_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_project_video_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT ck_project_video_clip_count CHECK (requested_clip_count BETWEEN 1 AND 5)
) ENGINE=InnoDB;

CREATE TABLE project_defaults (
  project_id BIGINT UNSIGNED PRIMARY KEY,
  revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
  target_platform VARCHAR(40) NOT NULL DEFAULT 'All platforms',
  objective VARCHAR(120) NOT NULL DEFAULT 'Grow reach',
  min_duration_ms INT UNSIGNED NOT NULL DEFAULT 15000,
  max_duration_ms INT UNSIGNED NOT NULL DEFAULT 45000,
  edit_intensity ENUM('calm','balanced','energetic') NOT NULL DEFAULT 'balanced',
  updated_by_user_id BIGINT UNSIGNED NOT NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_project_defaults_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_project_defaults_user FOREIGN KEY (updated_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_project_defaults_duration CHECK (max_duration_ms >= min_duration_ms AND min_duration_ms BETWEEN 1000 AND 90000 AND max_duration_ms BETWEEN 1000 AND 90000)
) ENGINE=InnoDB;

CREATE TABLE project_video_setting_overrides (
  video_id BIGINT UNSIGNED NOT NULL,
  setting_key ENUM('target_platform','objective','min_duration_ms','max_duration_ms','edit_intensity') NOT NULL,
  value_json JSON NOT NULL,
  updated_by_user_id BIGINT UNSIGNED NOT NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (video_id, setting_key),
  CONSTRAINT fk_video_setting_video FOREIGN KEY (video_id) REFERENCES project_videos(video_id) ON DELETE CASCADE,
  CONSTRAINT fk_video_setting_user FOREIGN KEY (updated_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE upload_requests (
  upload_request_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  workspace_id BIGINT UNSIGNED NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  requested_project_id BIGINT UNSIGNED NULL,
  project_id BIGINT UNSIGNED NULL,
  video_id BIGINT UNSIGNED NULL,
  media_asset_id BIGINT UNSIGNED NULL,
  status ENUM('processing','completed','failed') NOT NULL DEFAULT 'processing',
  error_code VARCHAR(80) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_upload_request (requested_by_user_id, request_id),
  CONSTRAINT fk_upload_request_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_upload_request_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_upload_requested_project FOREIGN KEY (requested_project_id) REFERENCES projects(project_id) ON DELETE SET NULL,
  CONSTRAINT fk_upload_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE SET NULL,
  CONSTRAINT fk_upload_video FOREIGN KEY (video_id) REFERENCES project_videos(video_id) ON DELETE SET NULL,
  CONSTRAINT fk_upload_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE media_streams (
  media_stream_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  stream_index SMALLINT UNSIGNED NOT NULL,
  stream_type ENUM('video','audio','subtitle') NOT NULL,
  codec_name VARCHAR(64) NULL,
  language_code VARCHAR(16) NULL,
  sample_rate_hz INT UNSIGNED NULL,
  channel_count SMALLINT UNSIGNED NULL,
  UNIQUE KEY uq_asset_stream (media_asset_id, stream_index),
  CONSTRAINT fk_stream_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE brand_kits (
  brand_kit_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(120) NOT NULL,
  primary_color CHAR(7) NULL,
  secondary_color CHAR(7) NULL,
  accent_color CHAR(7) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_workspace_brand (workspace_id, name),
  CONSTRAINT fk_brand_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE brand_assets (
  brand_kit_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  brand_asset_role ENUM('logo','font','intro','outro','watermark') NOT NULL,
  PRIMARY KEY (brand_kit_id, media_asset_id, brand_asset_role),
  CONSTRAINT fk_brand_asset_kit FOREIGN KEY (brand_kit_id) REFERENCES brand_kits(brand_kit_id) ON DELETE CASCADE,
  CONSTRAINT fk_brand_asset_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE caption_styles (
  caption_style_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(120) NOT NULL,
  style_config JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_workspace_caption_style (workspace_id, name),
  CONSTRAINT fk_caption_style_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE project_comments (
  project_comment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  parent_comment_id BIGINT UNSIGNED NULL,
  body TEXT NOT NULL,
  timeline_ms BIGINT UNSIGNED NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  resolved_at DATETIME(3) NULL,
  CONSTRAINT fk_comment_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_comment_user FOREIGN KEY (user_id) REFERENCES users(user_id),
  CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id) REFERENCES project_comments(project_comment_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE approval_requests (
  approval_request_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  reviewer_user_id BIGINT UNSIGNED NOT NULL,
  status ENUM('pending','approved','changes_requested','cancelled') NOT NULL DEFAULT 'pending',
  requested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  decided_at DATETIME(3) NULL,
  CONSTRAINT fk_approval_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_approval_requester FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_approval_reviewer FOREIGN KEY (reviewer_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE notifications (
  notification_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NULL,
  notification_kind VARCHAR(48) NOT NULL,
  title VARCHAR(180) NOT NULL,
  body VARCHAR(1000) NULL,
  read_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_notification_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_notification_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  INDEX ix_notification_unread (user_id, read_at, created_at)
) ENGINE=InnoDB;

CREATE TABLE ai_models (
  ai_model_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  model_key VARCHAR(80) NOT NULL UNIQUE,
  display_name VARCHAR(120) NOT NULL,
  capability ENUM('language','speech','vision','ranking','audio','multimodal') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE ai_model_versions (
  ai_model_version_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  ai_model_id BIGINT UNSIGNED NOT NULL,
  version_label VARCHAR(80) NOT NULL,
  artifact_uri VARCHAR(1024) NULL,
  checksum_sha256 CHAR(64) NULL,
  status ENUM('draft','evaluation','canary','production','retired','rejected') NOT NULL DEFAULT 'draft',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_model_version (ai_model_id, version_label),
  CONSTRAINT fk_model_version_model FOREIGN KEY (ai_model_id) REFERENCES ai_models(ai_model_id)
) ENGINE=InnoDB;

CREATE TABLE system_policies (
  system_policy_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  policy_key VARCHAR(80) NOT NULL UNIQUE,
  display_name VARCHAR(120) NOT NULL,
  policy_scope ENUM('generation','ranking','hooks','captions','beat_sync','safety','render') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE policy_versions (
  policy_version_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  system_policy_id BIGINT UNSIGNED NOT NULL,
  version_label VARCHAR(80) NOT NULL,
  schema_version VARCHAR(32) NOT NULL,
  policy_config JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_policy_version (system_policy_id, version_label),
  CONSTRAINT fk_policy_version_policy FOREIGN KEY (system_policy_id) REFERENCES system_policies(system_policy_id)
) ENGINE=InnoDB;

CREATE TABLE job_types (
  job_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type_key VARCHAR(48) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE job_statuses (
  job_status_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  status_key VARCHAR(32) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL,
  is_terminal BOOLEAN NOT NULL DEFAULT FALSE
) ENGINE=InnoDB;

CREATE TABLE processing_jobs (
  processing_job_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NULL,
  guideline_version_id BIGINT UNSIGNED NULL,
  job_type_id SMALLINT UNSIGNED NOT NULL,
  job_status_id SMALLINT UNSIGNED NOT NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  request_id VARCHAR(64) NULL,
  context_schema_version VARCHAR(32) NOT NULL DEFAULT 'context-envelope.v1',
  priority SMALLINT NOT NULL DEFAULT 0,
  progress_percent DECIMAL(5,2) NOT NULL DEFAULT 0,
  stage_key VARCHAR(48) NOT NULL DEFAULT 'queued',
  attempts SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  lease_token CHAR(64) NULL,
  lease_expires_at DATETIME(3) NULL,
  heartbeat_at DATETIME(3) NULL,
  max_attempts TINYINT UNSIGNED NOT NULL DEFAULT 3,
  policy_version VARCHAR(48) NOT NULL DEFAULT 'job-policy.v1',
  next_attempt_at DATETIME(3) NULL,
  checkpoint_schema_version VARCHAR(48) NOT NULL DEFAULT 'job-checkpoint.v1',
  checkpoint_data JSON NULL,
  timeout_seconds INT UNSIGNED NOT NULL DEFAULT 300,
  worker_id VARCHAR(96) NULL,
  cancel_requested_at DATETIME(3) NULL,
  cancel_requested_by_user_id BIGINT UNSIGNED NULL,
  cancel_reason VARCHAR(500) NULL,
  cancelled_at DATETIME(3) NULL,
  dead_lettered_at DATETIME(3) NULL,
  last_error_at DATETIME(3) NULL,
  lock_version BIGINT UNSIGNED NOT NULL DEFAULT 0,
  input_config JSON NULL,
  error_code VARCHAR(80) NULL,
  error_message TEXT NULL,
  queued_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_job_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_job_type FOREIGN KEY (job_type_id) REFERENCES job_types(job_type_id),
  CONSTRAINT fk_job_status FOREIGN KEY (job_status_id) REFERENCES job_statuses(job_status_id),
  CONSTRAINT fk_job_requester FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_job_cancel_requester FOREIGN KEY (cancel_requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_job_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_job_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  UNIQUE KEY uq_job_requester_request (requested_by_user_id,request_id),
  INDEX ix_job_queue (job_status_id, priority, queued_at),
  INDEX ix_job_video_status (video_id,job_status_id,queued_at),
  INDEX ix_job_guideline_status (guideline_version_id,job_status_id,queued_at),
  INDEX ix_job_document_lease (job_status_id,lease_expires_at,attempts),
  INDEX ix_job_due_queue (job_status_id,next_attempt_at,priority,queued_at),
  CONSTRAINT ck_job_progress CHECK (progress_percent >= 0 AND progress_percent <= 100),
  CONSTRAINT ck_job_attempt_limit CHECK (max_attempts BETWEEN 1 AND 20),
  CONSTRAINT ck_job_timeout CHECK (timeout_seconds BETWEEN 1 AND 86400)
) ENGINE=InnoDB;

CREATE TABLE job_stage_policies (
  job_stage_policy_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  job_type_id SMALLINT UNSIGNED NOT NULL,
  policy_version VARCHAR(48) NOT NULL,
  stage_key VARCHAR(48) NOT NULL,
  stage_order SMALLINT UNSIGNED NOT NULL,
  completed_progress_percent DECIMAL(5,2) NOT NULL,
  retry_safe BOOLEAN NOT NULL,
  checkpoint_key VARCHAR(64) NOT NULL,
  timeout_seconds INT UNSIGNED NOT NULL,
  max_attempts TINYINT UNSIGNED NOT NULL,
  cancellation_mode ENUM('cooperative','before_start_only','disabled') NOT NULL,
  backoff_base_seconds INT UNSIGNED NOT NULL,
  backoff_cap_seconds INT UNSIGNED NOT NULL,
  resource_limits JSON NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_job_stage_policy (job_type_id,policy_version,stage_key),
  UNIQUE KEY uq_job_stage_order (job_type_id,policy_version,stage_order),
  CONSTRAINT fk_job_stage_policy_type FOREIGN KEY (job_type_id) REFERENCES job_types(job_type_id),
  CONSTRAINT ck_job_stage_progress CHECK (completed_progress_percent >= 0 AND completed_progress_percent <= 100),
  CONSTRAINT ck_job_stage_attempts CHECK (max_attempts BETWEEN 1 AND 20),
  CONSTRAINT ck_job_stage_backoff CHECK (backoff_cap_seconds >= backoff_base_seconds)
) ENGINE=InnoDB;

CREATE TABLE job_attempts (
  job_attempt_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  processing_job_id BIGINT UNSIGNED NOT NULL,
  attempt_no SMALLINT UNSIGNED NOT NULL,
  lease_token CHAR(64) NOT NULL,
  worker_id VARCHAR(96) NOT NULL,
  resumed_checkpoint JSON NULL,
  started_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  heartbeat_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  finished_at DATETIME(3) NULL,
  outcome ENUM('running','succeeded','failed','cancelled','interrupted','retry_scheduled','needs_review','dead_lettered') NOT NULL DEFAULT 'running',
  error_code VARCHAR(80) NULL,
  retry_at DATETIME(3) NULL,
  UNIQUE KEY uq_job_attempt_no (processing_job_id,attempt_no),
  UNIQUE KEY uq_job_attempt_lease (processing_job_id,lease_token),
  INDEX ix_job_attempt_worker (worker_id,started_at),
  CONSTRAINT fk_job_attempt_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE job_events (
  job_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  processing_job_id BIGINT UNSIGNED NOT NULL,
  event_no INT UNSIGNED NOT NULL,
  event_type VARCHAR(48) NOT NULL,
  from_status VARCHAR(32) NULL,
  to_status VARCHAR(32) NULL,
  from_stage VARCHAR(48) NULL,
  to_stage VARCHAR(48) NULL,
  progress_percent DECIMAL(5,2) NULL,
  actor_type ENUM('user','worker','system') NOT NULL,
  actor_id VARCHAR(96) NOT NULL,
  event_data JSON NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_job_event_no (processing_job_id,event_no),
  INDEX ix_job_event_time (processing_job_id,created_at),
  CONSTRAINT fk_job_event_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE CASCADE
) ENGINE=InnoDB;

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
  UNIQUE KEY uq_guideline_ingest_request (requested_by_user_id, request_id),
  CONSTRAINT fk_guideline_ingest_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_guideline_ingest_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_ingest_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_guideline_ingest_asset FOREIGN KEY (original_media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE SET NULL,
  CONSTRAINT fk_guideline_ingest_version FOREIGN KEY (guideline_version_id) REFERENCES guideline_versions(guideline_version_id) ON DELETE SET NULL,
  CONSTRAINT fk_guideline_ingest_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE analysis_types (
  analysis_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type_key VARCHAR(48) NOT NULL UNIQUE,
  display_name VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE analysis_runs (
  analysis_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  analysis_type_id SMALLINT UNSIGNED NOT NULL,
  ai_model_version_id BIGINT UNSIGNED NULL,
  policy_version_id BIGINT UNSIGNED NULL,
  schema_version VARCHAR(32) NOT NULL,
  status ENUM('queued','running','succeeded','failed') NOT NULL DEFAULT 'queued',
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  UNIQUE KEY uq_analysis_job_type (processing_job_id, analysis_type_id),
  CONSTRAINT fk_analysis_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_analysis_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL,
  CONSTRAINT fk_analysis_type FOREIGN KEY (analysis_type_id) REFERENCES analysis_types(analysis_type_id),
  CONSTRAINT fk_analysis_model_version FOREIGN KEY (ai_model_version_id) REFERENCES ai_model_versions(ai_model_version_id),
  CONSTRAINT fk_analysis_policy_version FOREIGN KEY (policy_version_id) REFERENCES policy_versions(policy_version_id)
  ,CONSTRAINT fk_analysis_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id)
  ,INDEX ix_analysis_video_type (video_id,analysis_type_id,status)
) ENGINE=InnoDB;

CREATE TABLE transcripts (
  transcript_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  analysis_run_id BIGINT UNSIGNED NOT NULL UNIQUE,
  language_code VARCHAR(16) NOT NULL,
  full_text LONGTEXT NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_transcript_analysis FOREIGN KEY (analysis_run_id) REFERENCES analysis_runs(analysis_run_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE transcript_segments (
  transcript_segment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  transcript_id BIGINT UNSIGNED NOT NULL,
  sequence_no INT UNSIGNED NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  speaker_label VARCHAR(80) NULL,
  segment_text TEXT NOT NULL,
  confidence DECIMAL(6,5) NULL,
  UNIQUE KEY uq_transcript_sequence (transcript_id, sequence_no),
  CONSTRAINT fk_segment_transcript FOREIGN KEY (transcript_id) REFERENCES transcripts(transcript_id) ON DELETE CASCADE,
  CONSTRAINT ck_segment_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;

CREATE TABLE transcript_words (
  transcript_word_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  transcript_segment_id BIGINT UNSIGNED NOT NULL,
  sequence_no INT UNSIGNED NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  word_text VARCHAR(255) NOT NULL,
  probability DECIMAL(6,5) NULL,
  UNIQUE KEY uq_transcript_word_sequence (transcript_segment_id, sequence_no),
  CONSTRAINT fk_transcript_word_segment FOREIGN KEY (transcript_segment_id) REFERENCES transcript_segments(transcript_segment_id) ON DELETE CASCADE,
  CONSTRAINT ck_transcript_word_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;

CREATE TABLE shot_events (
  shot_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  analysis_run_id BIGINT UNSIGNED NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  transition_kind VARCHAR(32) NULL,
  confidence DECIMAL(6,5) NULL,
  CONSTRAINT fk_shot_analysis FOREIGN KEY (analysis_run_id) REFERENCES analysis_runs(analysis_run_id) ON DELETE CASCADE,
  CONSTRAINT ck_shot_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;

CREATE TABLE audio_events (
  audio_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  analysis_run_id BIGINT UNSIGNED NOT NULL,
  event_kind VARCHAR(48) NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  confidence DECIMAL(6,5) NULL,
  intensity DECIMAL(6,5) NULL,
  CONSTRAINT fk_audio_event_analysis FOREIGN KEY (analysis_run_id) REFERENCES analysis_runs(analysis_run_id) ON DELETE CASCADE,
  CONSTRAINT ck_audio_event_time CHECK (end_ms >= start_ms)
) ENGINE=InnoDB;

CREATE TABLE music_analyses (
  music_analysis_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  analysis_run_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  tempo_bpm DECIMAL(7,3) NULL,
  time_signature_numerator SMALLINT UNSIGNED NULL,
  confidence DECIMAL(6,5) NULL,
  UNIQUE KEY uq_music_analysis_asset (analysis_run_id, media_asset_id),
  CONSTRAINT fk_music_analysis_run FOREIGN KEY (analysis_run_id) REFERENCES analysis_runs(analysis_run_id) ON DELETE CASCADE,
  CONSTRAINT fk_music_analysis_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id)
) ENGINE=InnoDB;

CREATE TABLE beat_events (
  beat_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  music_analysis_id BIGINT UNSIGNED NOT NULL,
  beat_no INT UNSIGNED NOT NULL,
  at_ms BIGINT UNSIGNED NOT NULL,
  bar_no INT UNSIGNED NULL,
  beat_in_bar SMALLINT UNSIGNED NULL,
  strength DECIMAL(6,5) NULL,
  is_downbeat BOOLEAN NOT NULL DEFAULT FALSE,
  UNIQUE KEY uq_music_beat (music_analysis_id, beat_no),
  CONSTRAINT fk_beat_music_analysis FOREIGN KEY (music_analysis_id) REFERENCES music_analyses(music_analysis_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE music_sections (
  music_section_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  music_analysis_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  section_kind VARCHAR(32) NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  energy DECIMAL(6,5) NULL,
  UNIQUE KEY uq_music_section_sequence (music_analysis_id, sequence_no),
  CONSTRAINT fk_music_section_analysis FOREIGN KEY (music_analysis_id) REFERENCES music_analyses(music_analysis_id) ON DELETE CASCADE,
  CONSTRAINT ck_music_section_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;

CREATE TABLE niches (
  niche_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  parent_niche_id BIGINT UNSIGNED NULL,
  niche_key VARCHAR(120) NOT NULL UNIQUE,
  display_name VARCHAR(160) NOT NULL,
  description TEXT NULL,
  CONSTRAINT fk_niche_parent FOREIGN KEY (parent_niche_id) REFERENCES niches(niche_id)
) ENGINE=InnoDB;

CREATE TABLE niche_results (
  niche_result_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  analysis_run_id BIGINT UNSIGNED NOT NULL,
  niche_id BIGINT UNSIGNED NOT NULL,
  rank_no SMALLINT UNSIGNED NOT NULL,
  confidence DECIMAL(6,5) NOT NULL,
  reasoning TEXT NULL,
  UNIQUE KEY uq_niche_rank (analysis_run_id, rank_no),
  UNIQUE KEY uq_niche_result (analysis_run_id, niche_id),
  CONSTRAINT fk_niche_result_analysis FOREIGN KEY (analysis_run_id) REFERENCES analysis_runs(analysis_run_id) ON DELETE CASCADE,
  CONSTRAINT fk_niche_result_niche FOREIGN KEY (niche_id) REFERENCES niches(niche_id)
) ENGINE=InnoDB;

CREATE TABLE narrative_events (
  narrative_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  analysis_run_id BIGINT UNSIGNED NOT NULL,
  event_kind VARCHAR(48) NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  summary VARCHAR(500) NOT NULL,
  importance DECIMAL(6,5) NULL,
  CONSTRAINT fk_narrative_analysis FOREIGN KEY (analysis_run_id) REFERENCES analysis_runs(analysis_run_id) ON DELETE CASCADE,
  CONSTRAINT ck_narrative_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;

CREATE TABLE generation_runs (
  generation_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  ai_model_version_id BIGINT UNSIGNED NULL,
  ranking_model_version_id BIGINT UNSIGNED NULL,
  policy_version_id BIGINT UNSIGNED NULL,
  mode ENUM('simple','advanced') NOT NULL DEFAULT 'simple',
  schema_version VARCHAR(32) NOT NULL,
  status ENUM('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  completed_at DATETIME(3) NULL,
  CONSTRAINT fk_generation_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_generation_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL,
  CONSTRAINT fk_generation_requester FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_generation_model FOREIGN KEY (ai_model_version_id) REFERENCES ai_model_versions(ai_model_version_id),
  CONSTRAINT fk_generation_ranker FOREIGN KEY (ranking_model_version_id) REFERENCES ai_model_versions(ai_model_version_id),
  CONSTRAINT fk_generation_policy FOREIGN KEY (policy_version_id) REFERENCES policy_versions(policy_version_id)
  ,CONSTRAINT fk_generation_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id)
  ,INDEX ix_generation_video_status (video_id,status,generation_run_id)
) ENGINE=InnoDB;

CREATE TABLE generation_inputs (
  generation_run_id BIGINT UNSIGNED PRIMARY KEY,
  target_platform VARCHAR(40) NOT NULL,
  objective VARCHAR(120) NOT NULL,
  requested_niche_id BIGINT UNSIGNED NULL,
  min_duration_ms INT UNSIGNED NOT NULL,
  max_duration_ms INT UNSIGNED NOT NULL,
  requested_candidate_count SMALLINT UNSIGNED NOT NULL DEFAULT 3,
  clip_count_mode ENUM('fixed','ai') NOT NULL DEFAULT 'fixed',
  edit_intensity ENUM('calm','balanced','energetic') NOT NULL DEFAULT 'balanced',
  caption_style_id BIGINT UNSIGNED NULL,
  brand_kit_id BIGINT UNSIGNED NULL,
  music_asset_id BIGINT UNSIGNED NULL,
  music_mix_percent DECIMAL(5,2) NULL,
  speech_ducking_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  allow_b_roll BOOLEAN NOT NULL DEFAULT TRUE,
  allow_generated_hooks BOOLEAN NOT NULL DEFAULT TRUE,
  additional_instructions TEXT NULL,
  CONSTRAINT fk_generation_input_run FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id) ON DELETE CASCADE,
  CONSTRAINT fk_generation_input_niche FOREIGN KEY (requested_niche_id) REFERENCES niches(niche_id),
  CONSTRAINT fk_generation_input_caption FOREIGN KEY (caption_style_id) REFERENCES caption_styles(caption_style_id),
  CONSTRAINT fk_generation_input_brand FOREIGN KEY (brand_kit_id) REFERENCES brand_kits(brand_kit_id),
  CONSTRAINT fk_generation_input_music FOREIGN KEY (music_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT ck_generation_duration CHECK (max_duration_ms >= min_duration_ms),
  CONSTRAINT ck_generation_candidate_count CHECK (requested_candidate_count BETWEEN 1 AND 5)
) ENGINE=InnoDB;

CREATE TABLE generation_setting_snapshots (
  generation_run_id BIGINT UNSIGNED PRIMARY KEY,
  schema_version VARCHAR(32) NOT NULL DEFAULT 'project-settings.v1',
  project_defaults_revision BIGINT UNSIGNED NOT NULL,
  target_platform VARCHAR(40) NOT NULL,
  target_platform_source ENUM('project','video','request') NOT NULL,
  objective VARCHAR(120) NOT NULL,
  objective_source ENUM('project','video','request') NOT NULL,
  min_duration_ms INT UNSIGNED NOT NULL,
  min_duration_ms_source ENUM('project','video','request') NOT NULL,
  max_duration_ms INT UNSIGNED NOT NULL,
  max_duration_ms_source ENUM('project','video','request') NOT NULL,
  edit_intensity ENUM('calm','balanced','energetic') NOT NULL,
  edit_intensity_source ENUM('project','video','request') NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_generation_settings_run FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id) ON DELETE CASCADE,
  CONSTRAINT ck_generation_settings_duration CHECK (max_duration_ms >= min_duration_ms AND min_duration_ms BETWEEN 1000 AND 90000 AND max_duration_ms BETWEEN 1000 AND 90000)
) ENGINE=InnoDB;

CREATE TABLE batch_generation_requests (
  batch_generation_request_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  requested_by_user_id BIGINT UNSIGNED NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  project_videos_revision BIGINT UNSIGNED NOT NULL,
  status ENUM('queued','running','succeeded','partial','failed','cancelled') NOT NULL DEFAULT 'queued',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_batch_request (requested_by_user_id, request_id),
  UNIQUE KEY uq_batch_project (batch_generation_request_id, project_id),
  CONSTRAINT fk_batch_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_batch_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_batch_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE batch_generation_items (
  batch_generation_request_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  processing_job_id BIGINT UNSIGNED NOT NULL,
  generation_run_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (batch_generation_request_id, video_id),
  UNIQUE KEY uq_batch_item_sequence (batch_generation_request_id, sequence_no),
  UNIQUE KEY uq_batch_item_job (processing_job_id),
  UNIQUE KEY uq_batch_item_generation (generation_run_id),
  CONSTRAINT fk_batch_item_batch FOREIGN KEY (batch_generation_request_id, project_id) REFERENCES batch_generation_requests(batch_generation_request_id, project_id) ON DELETE CASCADE,
  CONSTRAINT fk_batch_item_video FOREIGN KEY (video_id, project_id) REFERENCES project_videos(video_id, project_id),
  CONSTRAINT fk_batch_item_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id),
  CONSTRAINT fk_batch_item_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id)
) ENGINE=InnoDB;

CREATE TABLE clip_candidates (
  clip_candidate_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  generation_run_id BIGINT UNSIGNED NOT NULL,
  rank_no SMALLINT UNSIGNED NOT NULL,
  title VARCHAR(180) NOT NULL,
  summary VARCHAR(600) NULL,
  duration_ms BIGINT UNSIGNED NOT NULL,
  overall_score DECIMAL(6,3) NOT NULL,
  status ENUM('proposed','selected','rejected','editing','exported') NOT NULL DEFAULT 'proposed',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_candidate_rank (generation_run_id, rank_no),
  CONSTRAINT fk_candidate_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE clip_source_segments (
  clip_source_segment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  clip_candidate_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  source_start_ms BIGINT UNSIGNED NOT NULL,
  source_end_ms BIGINT UNSIGNED NOT NULL,
  output_start_ms BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_candidate_segment_sequence (clip_candidate_id, sequence_no),
  CONSTRAINT fk_source_segment_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE CASCADE,
  CONSTRAINT fk_source_segment_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT ck_source_segment_time CHECK (source_end_ms > source_start_ms)
) ENGINE=InnoDB;

CREATE TABLE score_types (
  score_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  score_key VARCHAR(48) NOT NULL UNIQUE,
  display_name VARCHAR(100) NOT NULL,
  description VARCHAR(500) NULL
) ENGINE=InnoDB;

CREATE TABLE candidate_scores (
  clip_candidate_id BIGINT UNSIGNED NOT NULL,
  score_type_id SMALLINT UNSIGNED NOT NULL,
  score_value DECIMAL(6,3) NOT NULL,
  weight_value DECIMAL(6,3) NOT NULL,
  reasoning VARCHAR(1000) NULL,
  PRIMARY KEY (clip_candidate_id, score_type_id),
  CONSTRAINT fk_candidate_score_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE CASCADE,
  CONSTRAINT fk_candidate_score_type FOREIGN KEY (score_type_id) REFERENCES score_types(score_type_id)
) ENGINE=InnoDB;

CREATE TABLE hook_families (
  hook_family_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  niche_id BIGINT UNSIGNED NULL,
  family_key VARCHAR(100) NOT NULL,
  display_name VARCHAR(140) NOT NULL,
  reasoning_principle TEXT NOT NULL,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY uq_hook_family_niche (niche_id, family_key),
  CONSTRAINT fk_hook_family_niche FOREIGN KEY (niche_id) REFERENCES niches(niche_id)
) ENGINE=InnoDB;

CREATE TABLE candidate_hooks (
  candidate_hook_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  clip_candidate_id BIGINT UNSIGNED NOT NULL,
  hook_family_id BIGINT UNSIGNED NULL,
  hook_text VARCHAR(500) NOT NULL,
  is_spoken_source BOOLEAN NOT NULL DEFAULT FALSE,
  is_selected BOOLEAN NOT NULL DEFAULT FALSE,
  truthfulness_notes VARCHAR(1000) NULL,
  reasoning VARCHAR(1000) NULL,
  CONSTRAINT fk_candidate_hook_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE CASCADE,
  CONSTRAINT fk_candidate_hook_family FOREIGN KEY (hook_family_id) REFERENCES hook_families(hook_family_id)
) ENGINE=InnoDB;

CREATE TABLE edits (
  edit_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NULL,
  clip_candidate_id BIGINT UNSIGNED NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(180) NOT NULL,
  current_edit_version_id BIGINT UNSIGNED NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_edit_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE SET NULL,
  CONSTRAINT fk_edit_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_edit_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  INDEX ix_edit_video (video_id,created_at)
) ENGINE=InnoDB;

CREATE TABLE edit_versions (
  edit_version_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_id BIGINT UNSIGNED NOT NULL,
  parent_edit_version_id BIGINT UNSIGNED NULL,
  restored_from_edit_version_id BIGINT UNSIGNED NULL,
  version_no INT UNSIGNED NOT NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  actor_type ENUM('user','system','request') NOT NULL,
  source_kind ENUM('manual','chat','regeneration','repair','undo','restore') NOT NULL,
  request_source VARCHAR(80) NOT NULL,
  request_id VARCHAR(64) NOT NULL,
  action_key VARCHAR(80) NOT NULL,
  instruction_text TEXT NULL,
  context_schema_version VARCHAR(48) NOT NULL DEFAULT 'context-envelope.v1',
  workspace_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NOT NULL,
  clip_candidate_id BIGINT UNSIGNED NULL,
  guideline_version_id BIGINT UNSIGNED NULL,
  chat_scope_key VARCHAR(64) NULL,
  generation_run_id BIGINT UNSIGNED NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  project_defaults_revision BIGINT UNSIGNED NULL,
  policy_version_id BIGINT UNSIGNED NULL,
  state_schema_version VARCHAR(48) NOT NULL DEFAULT 'edit-state.v1',
  state_snapshot JSON NOT NULL,
  affected_properties JSON NOT NULL,
  preserved_properties JSON NOT NULL,
  locks_snapshot JSON NOT NULL,
  component_versions JSON NOT NULL,
  version_checksum CHAR(64) NOT NULL,
  change_summary VARCHAR(500) NULL,
  duration_ms BIGINT UNSIGNED NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_edit_version (edit_id, version_no),
  UNIQUE KEY uq_edit_version_request (edit_id, request_id),
  UNIQUE KEY uq_edit_version_identity (edit_version_id, edit_id),
  CONSTRAINT fk_edit_version_edit FOREIGN KEY (edit_id) REFERENCES edits(edit_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_version_parent FOREIGN KEY (parent_edit_version_id,edit_id) REFERENCES edit_versions(edit_version_id,edit_id),
  CONSTRAINT fk_edit_version_restored FOREIGN KEY (restored_from_edit_version_id,edit_id) REFERENCES edit_versions(edit_version_id,edit_id),
  CONSTRAINT fk_edit_version_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_edit_version_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  CONSTRAINT fk_edit_version_project FOREIGN KEY (project_id) REFERENCES projects(project_id),
  CONSTRAINT fk_edit_version_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_edit_version_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE SET NULL,
  CONSTRAINT fk_edit_version_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  CONSTRAINT fk_edit_version_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id) ON DELETE SET NULL,
  CONSTRAINT fk_edit_version_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL,
  CONSTRAINT fk_edit_version_policy FOREIGN KEY (policy_version_id) REFERENCES policy_versions(policy_version_id),
  CONSTRAINT ck_edit_version_state_json CHECK (JSON_VALID(state_snapshot) AND JSON_VALID(affected_properties) AND JSON_VALID(preserved_properties) AND JSON_VALID(locks_snapshot) AND JSON_VALID(component_versions))
) ENGINE=InnoDB;

ALTER TABLE edits
  ADD CONSTRAINT fk_edit_current_version FOREIGN KEY (current_edit_version_id,edit_id) REFERENCES edit_versions(edit_version_id,edit_id);

CREATE TABLE edit_drafts (
  edit_draft_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  base_edit_version_id BIGINT UNSIGNED NOT NULL,
  draft_schema_version VARCHAR(48) NOT NULL DEFAULT 'edit-draft.v1',
  state_snapshot JSON NOT NULL,
  revision BIGINT UNSIGNED NOT NULL DEFAULT 1,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_edit_draft_actor (edit_id,user_id),
  CONSTRAINT fk_edit_draft_edit FOREIGN KEY (edit_id) REFERENCES edits(edit_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_draft_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_draft_base FOREIGN KEY (base_edit_version_id,edit_id) REFERENCES edit_versions(edit_version_id,edit_id),
  CONSTRAINT ck_edit_draft_state_json CHECK (JSON_VALID(state_snapshot))
) ENGINE=InnoDB;

CREATE TABLE edit_version_qa_references (
  edit_version_qa_reference_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  reference_type ENUM('processing_job','render_job','render_output','quality_result','compliance_result','repair_attempt') NOT NULL,
  reference_id BIGINT UNSIGNED NOT NULL,
  recorded_by_user_id BIGINT UNSIGNED NULL,
  reference_data JSON NULL,
  recorded_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_edit_version_qa_reference (edit_version_id,reference_type,reference_id),
  CONSTRAINT fk_edit_version_qa_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_version_qa_user FOREIGN KEY (recorded_by_user_id) REFERENCES users(user_id),
  CONSTRAINT ck_edit_version_qa_data CHECK (reference_data IS NULL OR JSON_VALID(reference_data))
) ENGINE=InnoDB;

CREATE TRIGGER trg_edit_versions_immutable
BEFORE UPDATE ON edit_versions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Committed edit versions are immutable';

CREATE TABLE edit_segments (
  edit_segment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  sequence_no SMALLINT UNSIGNED NOT NULL,
  source_start_ms BIGINT UNSIGNED NOT NULL,
  source_end_ms BIGINT UNSIGNED NOT NULL,
  output_start_ms BIGINT UNSIGNED NOT NULL,
  playback_rate DECIMAL(6,3) NOT NULL DEFAULT 1.000,
  audio_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY uq_edit_segment_sequence (edit_version_id, sequence_no),
  CONSTRAINT fk_edit_segment_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_segment_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT ck_edit_segment_time CHECK (source_end_ms > source_start_ms)
) ENGINE=InnoDB;

CREATE TABLE edit_audio_tracks (
  edit_audio_track_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  track_role ENUM('music','voiceover','effect') NOT NULL DEFAULT 'music',
  output_start_ms BIGINT UNSIGNED NOT NULL DEFAULT 0,
  source_start_ms BIGINT UNSIGNED NOT NULL DEFAULT 0,
  source_end_ms BIGINT UNSIGNED NULL,
  mix_percent DECIMAL(5,2) NOT NULL DEFAULT 20.00,
  speech_ducking_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  UNIQUE KEY uq_edit_audio_role (edit_version_id, track_role),
  CONSTRAINT fk_edit_audio_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_audio_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id),
  CONSTRAINT ck_edit_audio_bounds CHECK (source_end_ms IS NULL OR source_end_ms > source_start_ms)
) ENGINE=InnoDB;

CREATE TABLE caption_tracks (
  caption_track_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  caption_style_id BIGINT UNSIGNED NULL,
  language_code VARCHAR(16) NOT NULL,
  name VARCHAR(100) NOT NULL,
  is_burned_in BOOLEAN NOT NULL DEFAULT TRUE,
  placement ENUM('auto','top','bottom') NOT NULL DEFAULT 'auto',
  source_text_policy ENUM('auto','always') NOT NULL DEFAULT 'auto',
  source_text_detected BOOLEAN NOT NULL DEFAULT FALSE,
  rendered_in_output BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_caption_track_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_caption_track_style FOREIGN KEY (caption_style_id) REFERENCES caption_styles(caption_style_id)
) ENGINE=InnoDB;

CREATE TABLE caption_cues (
  caption_cue_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  caption_track_id BIGINT UNSIGNED NOT NULL,
  sequence_no INT UNSIGNED NOT NULL,
  source_transcript_segment_id BIGINT UNSIGNED NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  cue_text VARCHAR(1000) NOT NULL,
  confidence DECIMAL(6,5) NULL,
  emphasized_words JSON NULL,
  UNIQUE KEY uq_caption_cue_sequence (caption_track_id, sequence_no),
  CONSTRAINT fk_caption_cue_track FOREIGN KEY (caption_track_id) REFERENCES caption_tracks(caption_track_id) ON DELETE CASCADE,
  CONSTRAINT fk_caption_cue_segment FOREIGN KEY (source_transcript_segment_id) REFERENCES transcript_segments(transcript_segment_id) ON DELETE SET NULL,
  CONSTRAINT ck_caption_cue_time CHECK (end_ms > start_ms)
) ENGINE=InnoDB;

CREATE TABLE reframe_tracks (
  reframe_track_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  aspect_ratio VARCHAR(16) NOT NULL,
  tracking_mode ENUM('speaker','face','object','manual','auto') NOT NULL DEFAULT 'auto',
  UNIQUE KEY uq_reframe_version_ratio (edit_version_id, aspect_ratio),
  CONSTRAINT fk_reframe_track_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE reframe_keyframes (
  reframe_keyframe_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  reframe_track_id BIGINT UNSIGNED NOT NULL,
  at_ms BIGINT UNSIGNED NOT NULL,
  center_x DECIMAL(7,6) NOT NULL,
  center_y DECIMAL(7,6) NOT NULL,
  zoom DECIMAL(7,4) NOT NULL DEFAULT 1.0000,
  UNIQUE KEY uq_reframe_time (reframe_track_id, at_ms),
  CONSTRAINT fk_reframe_keyframe_track FOREIGN KEY (reframe_track_id) REFERENCES reframe_tracks(reframe_track_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE effect_types (
  effect_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  effect_key VARCHAR(48) NOT NULL UNIQUE,
  display_name VARCHAR(100) NOT NULL,
  effect_scope ENUM('video','audio','caption','transition','overlay') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE edit_effects (
  edit_effect_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  effect_type_id SMALLINT UNSIGNED NOT NULL,
  start_ms BIGINT UNSIGNED NOT NULL,
  end_ms BIGINT UNSIGNED NOT NULL,
  intensity DECIMAL(6,5) NULL,
  effect_config JSON NULL,
  source ENUM('ai','user','template') NOT NULL,
  CONSTRAINT fk_edit_effect_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_effect_type FOREIGN KEY (effect_type_id) REFERENCES effect_types(effect_type_id),
  CONSTRAINT ck_edit_effect_time CHECK (end_ms >= start_ms)
) ENGINE=InnoDB;

CREATE TABLE beat_sync_plans (
  beat_sync_plan_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  music_analysis_id BIGINT UNSIGNED NOT NULL,
  policy_version_id BIGINT UNSIGNED NULL,
  intensity ENUM('subtle','balanced','high') NOT NULL DEFAULT 'balanced',
  min_shot_duration_ms INT UNSIGNED NOT NULL DEFAULT 700,
  max_transitions_per_10s SMALLINT UNSIGNED NOT NULL DEFAULT 3,
  protect_speech BOOLEAN NOT NULL DEFAULT TRUE,
  protect_caption_readability BOOLEAN NOT NULL DEFAULT TRUE,
  status ENUM('draft','validated','applied','rejected') NOT NULL DEFAULT 'draft',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_beat_plan_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE,
  CONSTRAINT fk_beat_plan_music FOREIGN KEY (music_analysis_id) REFERENCES music_analyses(music_analysis_id),
  CONSTRAINT fk_beat_plan_policy FOREIGN KEY (policy_version_id) REFERENCES policy_versions(policy_version_id)
) ENGINE=InnoDB;

CREATE TABLE beat_sync_events (
  beat_sync_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  beat_sync_plan_id BIGINT UNSIGNED NOT NULL,
  beat_event_id BIGINT UNSIGNED NULL,
  effect_type_id SMALLINT UNSIGNED NOT NULL,
  at_ms BIGINT UNSIGNED NOT NULL,
  decision ENUM('apply','skip','shift') NOT NULL,
  shifted_to_ms BIGINT UNSIGNED NULL,
  decision_reason VARCHAR(500) NOT NULL,
  UNIQUE KEY uq_beat_plan_event_effect (beat_sync_plan_id, beat_event_id, effect_type_id),
  CONSTRAINT fk_beat_sync_event_plan FOREIGN KEY (beat_sync_plan_id) REFERENCES beat_sync_plans(beat_sync_plan_id) ON DELETE CASCADE,
  CONSTRAINT fk_beat_sync_event_beat FOREIGN KEY (beat_event_id) REFERENCES beat_events(beat_event_id),
  CONSTRAINT fk_beat_sync_event_effect FOREIGN KEY (effect_type_id) REFERENCES effect_types(effect_type_id)
) ENGINE=InnoDB;

CREATE TABLE render_presets (
  render_preset_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NULL,
  name VARCHAR(120) NOT NULL,
  width_px INT UNSIGNED NOT NULL,
  height_px INT UNSIGNED NOT NULL,
  frame_rate DECIMAL(6,3) NOT NULL,
  video_codec VARCHAR(64) NOT NULL,
  audio_codec VARCHAR(64) NOT NULL,
  bitrate_kbps INT UNSIGNED NULL,
  renderer_config JSON NULL,
  UNIQUE KEY uq_render_preset_workspace_name (workspace_id, name),
  CONSTRAINT fk_render_preset_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE render_jobs (
  render_job_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  video_id BIGINT UNSIGNED NOT NULL,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  render_preset_id BIGINT UNSIGNED NOT NULL,
  processing_job_id BIGINT UNSIGNED NULL,
  status ENUM('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  completed_at DATETIME(3) NULL,
  CONSTRAINT fk_render_job_edit_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id),
  CONSTRAINT fk_render_job_preset FOREIGN KEY (render_preset_id) REFERENCES render_presets(render_preset_id),
  CONSTRAINT fk_render_job_processing FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL,
  CONSTRAINT fk_render_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_render_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  INDEX ix_render_video_status (video_id,status,created_at)
) ENGINE=InnoDB;

CREATE TABLE render_outputs (
  render_output_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  render_job_id BIGINT UNSIGNED NOT NULL,
  media_asset_id BIGINT UNSIGNED NOT NULL,
  output_kind ENUM('video','thumbnail','caption_file','preview') NOT NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_render_output_kind (render_job_id, output_kind),
  CONSTRAINT fk_render_output_job FOREIGN KEY (render_job_id) REFERENCES render_jobs(render_job_id) ON DELETE CASCADE,
  CONSTRAINT fk_render_output_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id)
) ENGINE=InnoDB;

CREATE TABLE platform_accounts (
  platform_account_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  workspace_id BIGINT UNSIGNED NOT NULL,
  connected_by_user_id BIGINT UNSIGNED NOT NULL,
  platform_key VARCHAR(40) NOT NULL,
  external_account_id VARCHAR(191) NOT NULL,
  display_name VARCHAR(160) NOT NULL,
  encrypted_credentials BLOB NULL,
  credential_expires_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  revoked_at DATETIME(3) NULL,
  UNIQUE KEY uq_platform_external_account (platform_key, external_account_id),
  CONSTRAINT fk_platform_account_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_platform_account_user FOREIGN KEY (connected_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE publication_jobs (
  publication_job_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  render_output_id BIGINT UNSIGNED NOT NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  caption_text TEXT NULL,
  scheduled_at DATETIME(3) NULL,
  status ENUM('draft','scheduled','publishing','published','partially_failed','failed','cancelled') NOT NULL DEFAULT 'draft',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_publication_output FOREIGN KEY (render_output_id) REFERENCES render_outputs(render_output_id),
  CONSTRAINT fk_publication_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE publication_targets (
  publication_target_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  publication_job_id BIGINT UNSIGNED NOT NULL,
  platform_account_id BIGINT UNSIGNED NOT NULL,
  external_post_id VARCHAR(191) NULL,
  status ENUM('pending','publishing','published','failed','cancelled') NOT NULL DEFAULT 'pending',
  published_at DATETIME(3) NULL,
  error_message TEXT NULL,
  UNIQUE KEY uq_publication_platform (publication_job_id, platform_account_id),
  CONSTRAINT fk_publication_target_job FOREIGN KEY (publication_job_id) REFERENCES publication_jobs(publication_job_id) ON DELETE CASCADE,
  CONSTRAINT fk_publication_target_account FOREIGN KEY (platform_account_id) REFERENCES platform_accounts(platform_account_id)
) ENGINE=InnoDB;

CREATE TABLE performance_snapshots (
  performance_snapshot_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  publication_target_id BIGINT UNSIGNED NOT NULL,
  captured_at DATETIME(3) NOT NULL,
  view_count BIGINT UNSIGNED NULL,
  like_count BIGINT UNSIGNED NULL,
  comment_count BIGINT UNSIGNED NULL,
  share_count BIGINT UNSIGNED NULL,
  save_count BIGINT UNSIGNED NULL,
  average_watch_ms BIGINT UNSIGNED NULL,
  completion_rate DECIMAL(7,6) NULL,
  click_through_rate DECIMAL(7,6) NULL,
  UNIQUE KEY uq_performance_capture (publication_target_id, captured_at),
  CONSTRAINT fk_performance_publication FOREIGN KEY (publication_target_id) REFERENCES publication_targets(publication_target_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE feedback_types (
  feedback_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type_key VARCHAR(48) NOT NULL UNIQUE,
  display_name VARCHAR(100) NOT NULL,
  polarity ENUM('positive','negative','neutral','mixed') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE feedback_events (
  feedback_event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  project_id BIGINT UNSIGNED NOT NULL,
  feedback_type_id SMALLINT UNSIGNED NOT NULL,
  source_surface VARCHAR(64) NOT NULL,
  client_event_id CHAR(36) NOT NULL,
  note_text VARCHAR(2000) NULL,
  occurred_at DATETIME(3) NOT NULL,
  received_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_feedback_client_event (user_id, client_event_id),
  CONSTRAINT fk_feedback_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_feedback_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  CONSTRAINT fk_feedback_type FOREIGN KEY (feedback_type_id) REFERENCES feedback_types(feedback_type_id),
  INDEX ix_feedback_user_time (user_id, occurred_at)
) ENGINE=InnoDB;

CREATE TABLE candidate_feedback (
  feedback_event_id BIGINT UNSIGNED PRIMARY KEY,
  clip_candidate_id BIGINT UNSIGNED NOT NULL,
  action ENUM('viewed','selected','liked','disliked','rejected','exported') NOT NULL,
  CONSTRAINT fk_candidate_feedback_event FOREIGN KEY (feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_candidate_feedback_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE edit_feedback (
  feedback_event_id BIGINT UNSIGNED PRIMARY KEY,
  edit_version_id BIGINT UNSIGNED NOT NULL,
  changed_field VARCHAR(80) NOT NULL,
  before_value JSON NULL,
  after_value JSON NULL,
  CONSTRAINT fk_edit_feedback_event FOREIGN KEY (feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_edit_feedback_version FOREIGN KEY (edit_version_id) REFERENCES edit_versions(edit_version_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE caption_feedback (
  feedback_event_id BIGINT UNSIGNED PRIMARY KEY,
  caption_cue_id BIGINT UNSIGNED NOT NULL,
  original_text VARCHAR(1000) NOT NULL,
  corrected_text VARCHAR(1000) NOT NULL,
  timing_changed BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT fk_caption_feedback_event FOREIGN KEY (feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_caption_feedback_cue FOREIGN KEY (caption_cue_id) REFERENCES caption_cues(caption_cue_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE beat_sync_feedback (
  feedback_event_id BIGINT UNSIGNED PRIMARY KEY,
  beat_sync_event_id BIGINT UNSIGNED NOT NULL,
  action ENUM('kept','removed','shifted','changed_effect') NOT NULL,
  user_preferred_at_ms BIGINT UNSIGNED NULL,
  preferred_effect_type_id SMALLINT UNSIGNED NULL,
  CONSTRAINT fk_beat_feedback_event FOREIGN KEY (feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_beat_feedback_sync_event FOREIGN KEY (beat_sync_event_id) REFERENCES beat_sync_events(beat_sync_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_beat_feedback_effect FOREIGN KEY (preferred_effect_type_id) REFERENCES effect_types(effect_type_id)
) ENGINE=InnoDB;

CREATE TABLE preference_types (
  preference_type_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  preference_key VARCHAR(64) NOT NULL UNIQUE,
  display_name VARCHAR(120) NOT NULL,
  value_schema JSON NOT NULL
) ENGINE=InnoDB;

CREATE TABLE user_preferences (
  user_preference_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  preference_type_id SMALLINT UNSIGNED NOT NULL,
  niche_id BIGINT UNSIGNED NULL,
  source_feedback_event_id BIGINT UNSIGNED NULL,
  preference_value JSON NOT NULL,
  confidence DECIMAL(6,5) NOT NULL,
  effective_from DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  effective_to DATETIME(3) NULL,
  CONSTRAINT fk_user_preference_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_user_preference_type FOREIGN KEY (preference_type_id) REFERENCES preference_types(preference_type_id),
  CONSTRAINT fk_user_preference_niche FOREIGN KEY (niche_id) REFERENCES niches(niche_id),
  CONSTRAINT fk_user_preference_feedback FOREIGN KEY (source_feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE SET NULL,
  INDEX ix_current_preference (user_id, preference_type_id, niche_id, effective_to)
) ENGINE=InnoDB;

CREATE TABLE data_consents (
  data_consent_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  purpose_key VARCHAR(64) NOT NULL,
  consent_version VARCHAR(32) NOT NULL,
  decision ENUM('granted','denied','withdrawn') NOT NULL,
  decided_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  supersedes_consent_id BIGINT UNSIGNED NULL,
  CONSTRAINT fk_data_consent_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_data_consent_supersedes FOREIGN KEY (supersedes_consent_id) REFERENCES data_consents(data_consent_id),
  INDEX ix_consent_current (user_id, purpose_key, decided_at)
) ENGINE=InnoDB;

CREATE TABLE training_consents (
  training_consent_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  workspace_id BIGINT UNSIGNED NOT NULL,
  consent_scope ENUM('feedback_only','feedback_and_derived_text','media_samples') NOT NULL,
  decision ENUM('granted','denied','withdrawn') NOT NULL,
  policy_version VARCHAR(32) NOT NULL,
  decided_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  supersedes_consent_id BIGINT UNSIGNED NULL,
  CONSTRAINT fk_training_consent_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_training_consent_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_training_consent_supersedes FOREIGN KEY (supersedes_consent_id) REFERENCES training_consents(training_consent_id),
  INDEX ix_training_consent_current (user_id, workspace_id, decided_at)
) ENGINE=InnoDB;

CREATE TABLE data_provenance (
  data_provenance_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  feedback_event_id BIGINT UNSIGNED NOT NULL UNIQUE,
  training_consent_id BIGINT UNSIGNED NULL,
  origin_asset_id BIGINT UNSIGNED NULL,
  collection_purpose VARCHAR(120) NOT NULL,
  retention_until DATETIME(3) NULL,
  contains_personal_data BOOLEAN NOT NULL DEFAULT FALSE,
  redaction_status ENUM('not_required','pending','complete','failed') NOT NULL DEFAULT 'not_required',
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_provenance_feedback FOREIGN KEY (feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_provenance_consent FOREIGN KEY (training_consent_id) REFERENCES training_consents(training_consent_id),
  CONSTRAINT fk_provenance_asset FOREIGN KEY (origin_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE training_examples (
  training_example_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  feedback_event_id BIGINT UNSIGNED NOT NULL UNIQUE,
  data_provenance_id BIGINT UNSIGNED NOT NULL,
  task_type ENUM('ranking','hook_selection','boundary','caption','reframe','beat_sync','niche') NOT NULL,
  input_schema_version VARCHAR(32) NOT NULL,
  input_payload JSON NOT NULL,
  output_payload JSON NULL,
  quality_status ENUM('pending','accepted','rejected','quarantined','deleted') NOT NULL DEFAULT 'pending',
  validated_by_user_id BIGINT UNSIGNED NULL,
  validated_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_training_example_feedback FOREIGN KEY (feedback_event_id) REFERENCES feedback_events(feedback_event_id) ON DELETE CASCADE,
  CONSTRAINT fk_training_example_provenance FOREIGN KEY (data_provenance_id) REFERENCES data_provenance(data_provenance_id),
  CONSTRAINT fk_training_example_validator FOREIGN KEY (validated_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE training_labels (
  training_label_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  training_example_id BIGINT UNSIGNED NOT NULL,
  label_key VARCHAR(80) NOT NULL,
  label_value JSON NOT NULL,
  label_source ENUM('implicit_user_action','explicit_user_rating','human_review','platform_metric','rule') NOT NULL,
  confidence DECIMAL(6,5) NOT NULL,
  UNIQUE KEY uq_training_label (training_example_id, label_key, label_source),
  CONSTRAINT fk_training_label_example FOREIGN KEY (training_example_id) REFERENCES training_examples(training_example_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE datasets (
  dataset_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  dataset_key VARCHAR(100) NOT NULL,
  version_label VARCHAR(80) NOT NULL,
  task_type ENUM('ranking','hook_selection','boundary','caption','reframe','beat_sync','niche') NOT NULL,
  status ENUM('draft','frozen','retired') NOT NULL DEFAULT 'draft',
  manifest_sha256 CHAR(64) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  frozen_at DATETIME(3) NULL,
  UNIQUE KEY uq_dataset_version (dataset_key, version_label)
) ENGINE=InnoDB;

CREATE TABLE dataset_examples (
  dataset_id BIGINT UNSIGNED NOT NULL,
  training_example_id BIGINT UNSIGNED NOT NULL,
  split_kind ENUM('train','validation','test','safety','holdout') NOT NULL,
  included_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (dataset_id, training_example_id),
  CONSTRAINT fk_dataset_example_dataset FOREIGN KEY (dataset_id) REFERENCES datasets(dataset_id) ON DELETE CASCADE,
  CONSTRAINT fk_dataset_example_example FOREIGN KEY (training_example_id) REFERENCES training_examples(training_example_id)
) ENGINE=InnoDB;

CREATE TABLE training_runs (
  training_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  dataset_id BIGINT UNSIGNED NOT NULL,
  base_model_version_id BIGINT UNSIGNED NOT NULL,
  output_model_version_id BIGINT UNSIGNED NULL,
  training_config JSON NOT NULL,
  random_seed BIGINT UNSIGNED NOT NULL,
  code_commit_sha CHAR(40) NULL,
  status ENUM('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  started_at DATETIME(3) NULL,
  completed_at DATETIME(3) NULL,
  CONSTRAINT fk_training_run_dataset FOREIGN KEY (dataset_id) REFERENCES datasets(dataset_id),
  CONSTRAINT fk_training_run_base_model FOREIGN KEY (base_model_version_id) REFERENCES ai_model_versions(ai_model_version_id),
  CONSTRAINT fk_training_run_output_model FOREIGN KEY (output_model_version_id) REFERENCES ai_model_versions(ai_model_version_id)
) ENGINE=InnoDB;

CREATE TABLE evaluation_runs (
  evaluation_run_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  training_run_id BIGINT UNSIGNED NOT NULL,
  evaluation_dataset_id BIGINT UNSIGNED NOT NULL,
  metric_key VARCHAR(80) NOT NULL,
  metric_value DECIMAL(12,6) NOT NULL,
  threshold_value DECIMAL(12,6) NULL,
  passed BOOLEAN NOT NULL,
  evaluated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  UNIQUE KEY uq_training_evaluation_metric (training_run_id, evaluation_dataset_id, metric_key),
  CONSTRAINT fk_evaluation_training_run FOREIGN KEY (training_run_id) REFERENCES training_runs(training_run_id) ON DELETE CASCADE,
  CONSTRAINT fk_evaluation_dataset FOREIGN KEY (evaluation_dataset_id) REFERENCES datasets(dataset_id)
) ENGINE=InnoDB;

CREATE TABLE model_promotions (
  model_promotion_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  ai_model_version_id BIGINT UNSIGNED NOT NULL,
  training_run_id BIGINT UNSIGNED NOT NULL,
  promoted_by_user_id BIGINT UNSIGNED NOT NULL,
  from_status ENUM('draft','evaluation','canary','production','retired','rejected') NOT NULL,
  to_status ENUM('evaluation','canary','production','retired','rejected') NOT NULL,
  rollout_percent DECIMAL(5,2) NOT NULL DEFAULT 0,
  rollback_model_version_id BIGINT UNSIGNED NULL,
  rationale TEXT NOT NULL,
  promoted_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_promotion_model FOREIGN KEY (ai_model_version_id) REFERENCES ai_model_versions(ai_model_version_id),
  CONSTRAINT fk_promotion_training FOREIGN KEY (training_run_id) REFERENCES training_runs(training_run_id),
  CONSTRAINT fk_promotion_user FOREIGN KEY (promoted_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_promotion_rollback FOREIGN KEY (rollback_model_version_id) REFERENCES ai_model_versions(ai_model_version_id)
) ENGINE=InnoDB;

CREATE TABLE deletion_requests (
  deletion_request_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  request_scope ENUM('project','media','feedback','training','personalization','account') NOT NULL,
  project_id BIGINT UNSIGNED NULL,
  status ENUM('requested','verified','processing','completed','partially_completed','rejected') NOT NULL DEFAULT 'requested',
  requested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  completed_at DATETIME(3) NULL,
  outcome_notes TEXT NULL,
  CONSTRAINT fk_deletion_user FOREIGN KEY (user_id) REFERENCES users(user_id),
  CONSTRAINT fk_deletion_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- F48 generalized release registry, immutable lineage snapshots, safe telemetry,
-- deterministic alerting, and audited pause/promotion/rollback controls.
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

-- F36 Structured AI Edit Plan Engine + F38 Specialized Processing Pipeline
CREATE TABLE edit_plans (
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

CREATE TABLE edit_plan_actions (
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

CREATE TABLE edit_plan_executions (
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

CREATE TABLE edit_plan_events (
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

CREATE TABLE specialist_pipeline_runs (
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

CREATE TABLE specialist_stage_runs (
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

CREATE TABLE specialist_stage_cache (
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

CREATE TABLE pipeline_qa_handoffs (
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

CREATE TRIGGER trg_edit_plan_actions_immutable BEFORE UPDATE ON edit_plan_actions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='edit_plan_actions are immutable';
CREATE TRIGGER trg_edit_plan_executions_immutable BEFORE UPDATE ON edit_plan_executions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='edit_plan_executions are immutable';
CREATE TRIGGER trg_edit_plan_events_immutable BEFORE UPDATE ON edit_plan_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='edit_plan_events are immutable';
-- F05 AI Campaign Rule Extraction
CREATE TABLE guideline_text_anchors (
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

CREATE TABLE campaign_rule_extraction_batches (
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

CREATE TABLE campaign_rule_proposals (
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

CREATE TABLE campaign_rule_extraction_stage_runs (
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

CREATE TABLE campaign_rule_extraction_events (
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

-- Phase 14: F06 explicit user confirmation and immutable active campaign-rule versions.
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

-- Phase 15 / F07: deterministic D022 conflict detection, immutable resolution lineage, and explicit revalidation.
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
