ALTER TABLE projects
  ADD COLUMN create_request_id VARCHAR(64) NULL AFTER created_by_user_id,
  ADD COLUMN videos_revision BIGINT UNSIGNED NOT NULL DEFAULT 0 AFTER target_platform,
  ADD UNIQUE KEY uq_project_create_request (created_by_user_id,create_request_id);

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

INSERT INTO project_defaults(project_id,target_platform,objective,updated_by_user_id)
SELECT project_id,COALESCE(NULLIF(target_platform,''),'All platforms'),LEFT(COALESCE(NULLIF(objective,''),'Grow reach'),120),created_by_user_id
FROM projects;

CREATE TABLE project_video_setting_overrides (
  video_id BIGINT UNSIGNED NOT NULL,
  setting_key ENUM('target_platform','objective','min_duration_ms','max_duration_ms','edit_intensity') NOT NULL,
  value_json JSON NOT NULL,
  updated_by_user_id BIGINT UNSIGNED NOT NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (video_id,setting_key),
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
  UNIQUE KEY uq_upload_request (requested_by_user_id,request_id),
  CONSTRAINT fk_upload_request_user FOREIGN KEY (requested_by_user_id) REFERENCES users(user_id),
  CONSTRAINT fk_upload_request_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id) ON DELETE CASCADE,
  CONSTRAINT fk_upload_requested_project FOREIGN KEY (requested_project_id) REFERENCES projects(project_id) ON DELETE SET NULL,
  CONSTRAINT fk_upload_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE SET NULL,
  CONSTRAINT fk_upload_video FOREIGN KEY (video_id) REFERENCES project_videos(video_id) ON DELETE SET NULL,
  CONSTRAINT fk_upload_asset FOREIGN KEY (media_asset_id) REFERENCES media_assets(media_asset_id) ON DELETE SET NULL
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
  UNIQUE KEY uq_batch_request (requested_by_user_id,request_id),
  UNIQUE KEY uq_batch_project (batch_generation_request_id,project_id),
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
  PRIMARY KEY (batch_generation_request_id,video_id),
  UNIQUE KEY uq_batch_item_sequence (batch_generation_request_id,sequence_no),
  UNIQUE KEY uq_batch_item_job (processing_job_id),
  UNIQUE KEY uq_batch_item_generation (generation_run_id),
  CONSTRAINT fk_batch_item_batch FOREIGN KEY (batch_generation_request_id,project_id) REFERENCES batch_generation_requests(batch_generation_request_id,project_id) ON DELETE CASCADE,
  CONSTRAINT fk_batch_item_video FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  CONSTRAINT fk_batch_item_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id),
  CONSTRAINT fk_batch_item_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id)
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

INSERT INTO generation_setting_snapshots(
  generation_run_id,project_defaults_revision,target_platform,target_platform_source,objective,objective_source,
  min_duration_ms,min_duration_ms_source,max_duration_ms,max_duration_ms_source,edit_intensity,edit_intensity_source
)
SELECT gi.generation_run_id,COALESCE(pd.revision,1),gi.target_platform,'request',gi.objective,'request',
       gi.min_duration_ms,'request',gi.max_duration_ms,'request',gi.edit_intensity,'request'
FROM generation_inputs gi
INNER JOIN generation_runs gr ON gr.generation_run_id=gi.generation_run_id
LEFT JOIN project_defaults pd ON pd.project_id=gr.project_id;
