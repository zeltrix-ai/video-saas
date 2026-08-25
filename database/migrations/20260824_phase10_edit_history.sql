-- F45 Complete Edit History and Undo: immutable full-state lineage, exact core
-- context, optimistic concurrency, drafts, restore provenance and QA references.
SET NAMES utf8mb4;
SET time_zone = '+00:00';

ALTER TABLE edits
  ADD COLUMN IF NOT EXISTS current_edit_version_id BIGINT UNSIGNED NULL AFTER name;

ALTER TABLE edit_versions
  DROP FOREIGN KEY IF EXISTS fk_edit_version_parent;

ALTER TABLE edit_versions
  ADD COLUMN IF NOT EXISTS restored_from_edit_version_id BIGINT UNSIGNED NULL AFTER parent_edit_version_id,
  ADD COLUMN IF NOT EXISTS actor_type ENUM('user','system','request') NOT NULL DEFAULT 'user' AFTER created_by_user_id,
  ADD COLUMN IF NOT EXISTS source_kind ENUM('manual','chat','regeneration','repair','undo','restore') NOT NULL DEFAULT 'regeneration' AFTER actor_type,
  ADD COLUMN IF NOT EXISTS request_source VARCHAR(80) NOT NULL DEFAULT 'legacy:migrated' AFTER source_kind,
  ADD COLUMN IF NOT EXISTS request_id VARCHAR(64) NULL AFTER request_source,
  ADD COLUMN IF NOT EXISTS action_key VARCHAR(80) NOT NULL DEFAULT 'legacy_import' AFTER request_id,
  ADD COLUMN IF NOT EXISTS instruction_text TEXT NULL AFTER action_key,
  ADD COLUMN IF NOT EXISTS context_schema_version VARCHAR(48) NOT NULL DEFAULT 'context-envelope.v1' AFTER instruction_text,
  ADD COLUMN IF NOT EXISTS workspace_id BIGINT UNSIGNED NULL AFTER context_schema_version,
  ADD COLUMN IF NOT EXISTS project_id BIGINT UNSIGNED NULL AFTER workspace_id,
  ADD COLUMN IF NOT EXISTS video_id BIGINT UNSIGNED NULL AFTER project_id,
  ADD COLUMN IF NOT EXISTS clip_candidate_id BIGINT UNSIGNED NULL AFTER video_id,
  ADD COLUMN IF NOT EXISTS guideline_version_id BIGINT UNSIGNED NULL AFTER clip_candidate_id,
  ADD COLUMN IF NOT EXISTS chat_scope_key VARCHAR(64) NULL AFTER guideline_version_id,
  ADD COLUMN IF NOT EXISTS generation_run_id BIGINT UNSIGNED NULL AFTER chat_scope_key,
  ADD COLUMN IF NOT EXISTS processing_job_id BIGINT UNSIGNED NULL AFTER generation_run_id,
  ADD COLUMN IF NOT EXISTS project_defaults_revision BIGINT UNSIGNED NULL AFTER processing_job_id,
  ADD COLUMN IF NOT EXISTS policy_version_id BIGINT UNSIGNED NULL AFTER project_defaults_revision,
  ADD COLUMN IF NOT EXISTS state_schema_version VARCHAR(48) NOT NULL DEFAULT 'edit-state.v1' AFTER policy_version_id,
  ADD COLUMN IF NOT EXISTS state_snapshot JSON NULL AFTER state_schema_version,
  ADD COLUMN IF NOT EXISTS affected_properties JSON NULL AFTER state_snapshot,
  ADD COLUMN IF NOT EXISTS preserved_properties JSON NULL AFTER affected_properties,
  ADD COLUMN IF NOT EXISTS locks_snapshot JSON NULL AFTER preserved_properties,
  ADD COLUMN IF NOT EXISTS component_versions JSON NULL AFTER locks_snapshot,
  ADD COLUMN IF NOT EXISTS version_checksum CHAR(64) NULL AFTER component_versions;

UPDATE edit_versions ev
JOIN edits e ON e.edit_id=ev.edit_id
JOIN projects p ON p.project_id=e.project_id
LEFT JOIN clip_candidates c ON c.clip_candidate_id=e.clip_candidate_id
LEFT JOIN generation_runs gr ON gr.generation_run_id=c.generation_run_id
LEFT JOIN generation_setting_snapshots gss ON gss.generation_run_id=gr.generation_run_id
LEFT JOIN campaign_guidelines cg ON cg.project_id=e.project_id
LEFT JOIN edit_segments es ON es.edit_version_id=ev.edit_version_id AND es.sequence_no=1
SET ev.source_kind=IF(ev.version_no=1,'regeneration','manual'),
    ev.request_source=IF(ev.version_no=1,'worker:legacy-regeneration','editor:legacy-manual'),
    ev.request_id=CONCAT('legacy-edit-',ev.edit_version_id),
    ev.action_key=IF(ev.version_no=1,'initial_preview','legacy_commit'),
    ev.workspace_id=p.workspace_id,
    ev.project_id=e.project_id,
    ev.video_id=e.video_id,
    ev.clip_candidate_id=e.clip_candidate_id,
    ev.guideline_version_id=cg.current_guideline_version_id,
    ev.generation_run_id=gr.generation_run_id,
    ev.processing_job_id=gr.processing_job_id,
    ev.project_defaults_revision=gss.project_defaults_revision,
    ev.policy_version_id=gr.policy_version_id,
    ev.state_snapshot=JSON_OBJECT(
      'schema_version','edit-state.v1','legacy_import',TRUE,
      'source_start_ms',COALESCE(es.source_start_ms,0),
      'source_end_ms',COALESCE(es.source_end_ms,ev.duration_ms),
      'hook_text','', 'captions_enabled',EXISTS(SELECT 1 FROM caption_tracks ct WHERE ct.edit_version_id=ev.edit_version_id),
      'caption_style_id',NULL,'caption_placement','auto','source_text_policy','auto','caption_cues',JSON_ARRAY(),
      'reframe_mode','auto','music_asset_id',NULL,'music_mix_percent',20,'speech_ducking_enabled',TRUE,'beat_sync_strength','balanced'
    ),
    ev.affected_properties=JSON_ARRAY('legacy_import'),
    ev.preserved_properties=JSON_ARRAY(),
    ev.locks_snapshot=JSON_ARRAY(),
    ev.component_versions=JSON_OBJECT('migration','phase10','state_schema','edit-state.v1'),
    ev.version_checksum=SHA2(CONCAT(ev.edit_id,':',ev.version_no,':',ev.created_at,':',ev.duration_ms),256);

ALTER TABLE edit_versions
  MODIFY request_id VARCHAR(64) NOT NULL,
  MODIFY workspace_id BIGINT UNSIGNED NOT NULL,
  MODIFY project_id BIGINT UNSIGNED NOT NULL,
  MODIFY video_id BIGINT UNSIGNED NOT NULL,
  MODIFY state_snapshot JSON NOT NULL,
  MODIFY affected_properties JSON NOT NULL,
  MODIFY preserved_properties JSON NOT NULL,
  MODIFY locks_snapshot JSON NOT NULL,
  MODIFY component_versions JSON NOT NULL,
  MODIFY version_checksum CHAR(64) NOT NULL;

-- MariaDB must see the referenced composite identity index before creating the
-- self-referencing parent and restore foreign keys.
ALTER TABLE edit_versions
  ADD UNIQUE KEY uq_edit_version_request (edit_id,request_id),
  ADD UNIQUE KEY uq_edit_version_identity (edit_version_id,edit_id);

ALTER TABLE edit_versions
  ADD CONSTRAINT fk_edit_version_parent FOREIGN KEY (parent_edit_version_id,edit_id) REFERENCES edit_versions(edit_version_id,edit_id),
  ADD CONSTRAINT fk_edit_version_restored FOREIGN KEY (restored_from_edit_version_id,edit_id) REFERENCES edit_versions(edit_version_id,edit_id),
  ADD CONSTRAINT fk_edit_version_workspace FOREIGN KEY (workspace_id) REFERENCES workspaces(workspace_id),
  ADD CONSTRAINT fk_edit_version_project FOREIGN KEY (project_id) REFERENCES projects(project_id),
  ADD CONSTRAINT fk_edit_version_video_project FOREIGN KEY (video_id,project_id) REFERENCES project_videos(video_id,project_id),
  ADD CONSTRAINT fk_edit_version_candidate FOREIGN KEY (clip_candidate_id) REFERENCES clip_candidates(clip_candidate_id) ON DELETE SET NULL,
  ADD CONSTRAINT fk_edit_version_guideline_project FOREIGN KEY (guideline_version_id,project_id) REFERENCES guideline_versions(guideline_version_id,project_id),
  ADD CONSTRAINT fk_edit_version_generation FOREIGN KEY (generation_run_id) REFERENCES generation_runs(generation_run_id) ON DELETE SET NULL,
  ADD CONSTRAINT fk_edit_version_job FOREIGN KEY (processing_job_id) REFERENCES processing_jobs(processing_job_id) ON DELETE SET NULL,
  ADD CONSTRAINT fk_edit_version_policy FOREIGN KEY (policy_version_id) REFERENCES policy_versions(policy_version_id),
  ADD CONSTRAINT ck_edit_version_state_json CHECK (JSON_VALID(state_snapshot) AND JSON_VALID(affected_properties) AND JSON_VALID(preserved_properties) AND JSON_VALID(locks_snapshot) AND JSON_VALID(component_versions));

UPDATE edits e
JOIN (
  SELECT ev.edit_id,ev.edit_version_id
  FROM edit_versions ev
  JOIN (SELECT edit_id,MAX(version_no) version_no FROM edit_versions GROUP BY edit_id) latest
    ON latest.edit_id=ev.edit_id AND latest.version_no=ev.version_no
) current_version ON current_version.edit_id=e.edit_id
SET e.current_edit_version_id=current_version.edit_version_id;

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
