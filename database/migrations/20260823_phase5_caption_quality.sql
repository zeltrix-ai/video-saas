ALTER TABLE caption_tracks
  ADD COLUMN placement ENUM('auto','top','bottom') NOT NULL DEFAULT 'auto' AFTER is_burned_in,
  ADD COLUMN source_text_policy ENUM('auto','always') NOT NULL DEFAULT 'auto' AFTER placement,
  ADD COLUMN source_text_detected BOOLEAN NOT NULL DEFAULT FALSE AFTER source_text_policy,
  ADD COLUMN rendered_in_output BOOLEAN NOT NULL DEFAULT TRUE AFTER source_text_detected;

ALTER TABLE caption_cues
  ADD COLUMN confidence DECIMAL(6,5) NULL AFTER cue_text;

UPDATE ai_model_versions version
INNER JOIN ai_models model ON model.ai_model_id=version.ai_model_id
SET version.status='retired'
WHERE model.model_key='faster-whisper' AND version.version_label='tiny.en-local-v1';

INSERT INTO ai_model_versions(ai_model_id,version_label,artifact_uri,status)
SELECT ai_model_id,'small.en-local-v1','faster-whisper:small.en','production'
FROM ai_models WHERE model_key='faster-whisper'
ON DUPLICATE KEY UPDATE artifact_uri=VALUES(artifact_uri),status='production';
