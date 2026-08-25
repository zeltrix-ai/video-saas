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

INSERT INTO project_videos(project_id,media_asset_id,name,sort_order,status)
SELECT pa.project_id,pa.media_asset_id,LEFT(ma.original_filename,160),pa.sort_order,
       CASE WHEN ps.status_key='ready' THEN 'ready' WHEN ps.status_key IN ('analyzing','rendering') THEN 'analyzing' WHEN ps.status_key='failed' THEN 'failed' ELSE 'uploaded' END
FROM project_assets pa
INNER JOIN asset_roles ar ON ar.asset_role_id=pa.asset_role_id AND ar.role_key='primary_source'
INNER JOIN media_assets ma ON ma.media_asset_id=pa.media_asset_id
INNER JOIN projects p ON p.project_id=pa.project_id
INNER JOIN project_statuses ps ON ps.project_status_id=p.project_status_id;

ALTER TABLE processing_jobs
  ADD COLUMN video_id BIGINT UNSIGNED NULL AFTER project_id,
  ADD COLUMN request_id VARCHAR(64) NULL AFTER requested_by_user_id,
  ADD COLUMN context_schema_version VARCHAR(32) NOT NULL DEFAULT 'context-envelope.v1' AFTER request_id;
UPDATE processing_jobs j
INNER JOIN (SELECT project_id,MIN(video_id) AS video_id FROM project_videos GROUP BY project_id) pv ON pv.project_id=j.project_id
SET j.video_id=pv.video_id;
ALTER TABLE processing_jobs
  ADD INDEX ix_job_video_status (video_id,job_status_id,queued_at),
  ADD UNIQUE KEY uq_job_requester_request (requested_by_user_id,request_id),
  ADD CONSTRAINT fk_job_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id);

ALTER TABLE analysis_runs ADD COLUMN video_id BIGINT UNSIGNED NULL AFTER project_id;
UPDATE analysis_runs a
INNER JOIN (SELECT project_id,MIN(video_id) AS video_id FROM project_videos GROUP BY project_id) pv ON pv.project_id=a.project_id
SET a.video_id=pv.video_id;
ALTER TABLE analysis_runs
  ADD INDEX ix_analysis_video_type (video_id,analysis_type_id,status),
  ADD CONSTRAINT fk_analysis_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id);

ALTER TABLE generation_runs ADD COLUMN video_id BIGINT UNSIGNED NULL AFTER project_id;
UPDATE generation_runs g
INNER JOIN processing_jobs j ON j.processing_job_id=g.processing_job_id
SET g.video_id=j.video_id;
UPDATE generation_runs g
INNER JOIN (SELECT project_id,MIN(video_id) AS video_id FROM project_videos GROUP BY project_id) pv ON pv.project_id=g.project_id
SET g.video_id=pv.video_id WHERE g.video_id IS NULL;
ALTER TABLE generation_runs
  ADD INDEX ix_generation_video_status (video_id,status,generation_run_id),
  ADD CONSTRAINT fk_generation_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id);

ALTER TABLE edits ADD COLUMN video_id BIGINT UNSIGNED NULL AFTER project_id;
UPDATE edits e
INNER JOIN clip_candidates c ON c.clip_candidate_id=e.clip_candidate_id
INNER JOIN generation_runs g ON g.generation_run_id=c.generation_run_id
SET e.video_id=g.video_id;
UPDATE edits e
INNER JOIN (SELECT project_id,MIN(video_id) AS video_id FROM project_videos GROUP BY project_id) pv ON pv.project_id=e.project_id
SET e.video_id=pv.video_id WHERE e.video_id IS NULL;
ALTER TABLE edits
  ADD INDEX ix_edit_video (video_id,created_at),
  ADD CONSTRAINT fk_edit_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id);

ALTER TABLE render_jobs
  ADD COLUMN project_id BIGINT UNSIGNED NULL AFTER render_job_id,
  ADD COLUMN video_id BIGINT UNSIGNED NULL AFTER project_id;
UPDATE render_jobs rj
INNER JOIN edit_versions ev ON ev.edit_version_id=rj.edit_version_id
INNER JOIN edits e ON e.edit_id=ev.edit_id
SET rj.project_id=e.project_id,rj.video_id=e.video_id;
ALTER TABLE render_jobs
  MODIFY project_id BIGINT UNSIGNED NOT NULL,
  MODIFY video_id BIGINT UNSIGNED NOT NULL,
  ADD INDEX ix_render_video_status (video_id,status,created_at),
  ADD CONSTRAINT fk_render_project FOREIGN KEY (project_id) REFERENCES projects(project_id) ON DELETE CASCADE,
  ADD CONSTRAINT fk_render_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id);

UPDATE generation_inputs SET requested_candidate_count=5 WHERE requested_candidate_count>5;
ALTER TABLE generation_inputs
  MODIFY requested_candidate_count SMALLINT UNSIGNED NOT NULL DEFAULT 3,
  ADD COLUMN clip_count_mode ENUM('fixed','ai') NOT NULL DEFAULT 'fixed' AFTER requested_candidate_count,
  ADD CONSTRAINT ck_generation_candidate_count CHECK (requested_candidate_count BETWEEN 1 AND 5);
