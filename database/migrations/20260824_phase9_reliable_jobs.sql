-- F58 Reliable Job Management: deterministic leases, checkpoints, retries,
-- cancellation, resource policies and immutable audit.
SET NAMES utf8mb4;
SET time_zone = '+00:00';

INSERT INTO job_statuses(status_key,display_name,is_terminal) VALUES
  ('needs_review','Needs review',TRUE),
  ('dead_lettered','Dead lettered',TRUE)
ON DUPLICATE KEY UPDATE display_name=VALUES(display_name),is_terminal=VALUES(is_terminal);

ALTER TABLE processing_jobs
  ADD COLUMN policy_version VARCHAR(48) NOT NULL DEFAULT 'job-policy.v1' AFTER max_attempts,
  ADD COLUMN next_attempt_at DATETIME(3) NULL AFTER policy_version,
  ADD COLUMN checkpoint_schema_version VARCHAR(48) NOT NULL DEFAULT 'job-checkpoint.v1' AFTER next_attempt_at,
  ADD COLUMN checkpoint_data JSON NULL AFTER checkpoint_schema_version,
  ADD COLUMN timeout_seconds INT UNSIGNED NOT NULL DEFAULT 300 AFTER checkpoint_data,
  ADD COLUMN worker_id VARCHAR(96) NULL AFTER timeout_seconds,
  ADD COLUMN cancel_requested_at DATETIME(3) NULL AFTER worker_id,
  ADD COLUMN cancel_requested_by_user_id BIGINT UNSIGNED NULL AFTER cancel_requested_at,
  ADD COLUMN cancel_reason VARCHAR(500) NULL AFTER cancel_requested_by_user_id,
  ADD COLUMN cancelled_at DATETIME(3) NULL AFTER cancel_reason,
  ADD COLUMN dead_lettered_at DATETIME(3) NULL AFTER cancelled_at,
  ADD COLUMN last_error_at DATETIME(3) NULL AFTER dead_lettered_at,
  ADD COLUMN lock_version BIGINT UNSIGNED NOT NULL DEFAULT 0 AFTER last_error_at,
  ADD COLUMN updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) AFTER completed_at,
  ADD CONSTRAINT fk_job_cancel_requester FOREIGN KEY (cancel_requested_by_user_id) REFERENCES users(user_id),
  ADD INDEX ix_job_due_queue (job_status_id,next_attempt_at,priority,queued_at),
  ADD CONSTRAINT ck_job_progress CHECK (progress_percent >= 0 AND progress_percent <= 100),
  ADD CONSTRAINT ck_job_attempt_limit CHECK (max_attempts BETWEEN 1 AND 20),
  ADD CONSTRAINT ck_job_timeout CHECK (timeout_seconds BETWEEN 1 AND 86400);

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

INSERT INTO job_stage_policies(job_type_id,policy_version,stage_key,stage_order,completed_progress_percent,retry_safe,checkpoint_key,timeout_seconds,max_attempts,cancellation_mode,backoff_base_seconds,backoff_cap_seconds,resource_limits)
SELECT jt.job_type_id,'job-policy.v1',p.stage_key,p.stage_order,p.progress,p.retry_safe,'completed_stage',p.timeout_seconds,3,p.cancellation_mode,5,60,
       JSON_OBJECT('wall_seconds',p.wall_seconds,'memory_mb',p.memory_mb,'output_bytes',p.output_bytes)
FROM job_types jt
JOIN (
  SELECT 'generate' type_key,'queued' stage_key,0 stage_order,0 progress,TRUE retry_safe,3600 timeout_seconds,'cooperative' cancellation_mode,3600 wall_seconds,8192 memory_mb,2147483648 output_bytes UNION ALL
  SELECT 'generate','claimed',1,0,TRUE,3600,'cooperative',3600,8192,2147483648 UNION ALL SELECT 'generate','probing',2,2,TRUE,120,'cooperative',3600,8192,2147483648 UNION ALL
  SELECT 'generate','transcribing',3,8,TRUE,1800,'cooperative',3600,8192,2147483648 UNION ALL SELECT 'generate','structural_analysis',4,25,TRUE,600,'cooperative',3600,8192,2147483648 UNION ALL
  SELECT 'generate','sampling_frames',5,35,TRUE,600,'cooperative',3600,8192,2147483648 UNION ALL SELECT 'generate','qwen_analysis',6,45,TRUE,900,'cooperative',3600,8192,2147483648 UNION ALL
  SELECT 'generate','validating_candidates',7,55,TRUE,120,'cooperative',3600,8192,2147483648 UNION ALL SELECT 'generate','ranking',8,65,TRUE,120,'cooperative',3600,8192,2147483648 UNION ALL
  SELECT 'generate','rendering',9,75,TRUE,1800,'cooperative',3600,8192,2147483648 UNION ALL SELECT 'generate','saving_outputs',10,95,TRUE,300,'cooperative',3600,8192,2147483648 UNION ALL SELECT 'generate','complete',11,100,FALSE,300,'disabled',3600,8192,2147483648 UNION ALL
  SELECT 'render','queued',0,0,TRUE,1800,'cooperative',1800,4096,1073741824 UNION ALL SELECT 'render','claimed',1,0,TRUE,1800,'cooperative',1800,4096,1073741824 UNION ALL SELECT 'render','probing',2,2,TRUE,120,'cooperative',1800,4096,1073741824 UNION ALL
  SELECT 'render','audio_analysis',3,20,TRUE,600,'cooperative',1800,4096,1073741824 UNION ALL SELECT 'render','rendering',4,45,TRUE,1200,'cooperative',1800,4096,1073741824 UNION ALL SELECT 'render','saving_outputs',5,95,TRUE,300,'cooperative',1800,4096,1073741824 UNION ALL SELECT 'render','complete',6,100,FALSE,300,'disabled',1800,4096,1073741824 UNION ALL
  SELECT 'guideline_extract','queued',0,0,TRUE,300,'cooperative',300,512,5242880 UNION ALL SELECT 'guideline_extract','claimed',1,0,TRUE,300,'cooperative',300,512,5242880 UNION ALL SELECT 'guideline_extract','extracting_document',2,10,TRUE,300,'cooperative',300,512,5242880 UNION ALL SELECT 'guideline_extract','saving_outputs',3,90,TRUE,60,'cooperative',300,512,5242880 UNION ALL SELECT 'guideline_extract','complete',4,100,FALSE,300,'disabled',300,512,5242880
) p ON p.type_key=jt.type_key;

UPDATE processing_jobs j
JOIN job_types jt ON jt.job_type_id=j.job_type_id
SET j.timeout_seconds=CASE jt.type_key WHEN 'generate' THEN 3600 WHEN 'render' THEN 1800 ELSE 300 END,
    j.policy_version='job-policy.v1',j.checkpoint_schema_version='job-checkpoint.v1'
WHERE jt.type_key IN ('generate','render','guideline_extract');
