USE clip_saas;

INSERT INTO users (user_id, email, display_name, locale, timezone)
VALUES (1, 'local@takeclipps.test', 'Creator Mode', 'en', 'Asia/Dhaka');

INSERT INTO user_settings (user_id, theme, captions_default_on)
VALUES (1, 'dark', TRUE);

INSERT INTO workspaces (workspace_id, name, slug, owner_user_id)
VALUES (1, 'Personal workspace', 'personal-local', 1);

INSERT INTO workspace_members (workspace_id, user_id, role_id)
SELECT 1, 1, role_id FROM roles WHERE role_key = 'owner';

INSERT INTO caption_styles (caption_style_id, workspace_id, name, style_config)
VALUES (1, 1, 'Dynamic mobile', JSON_OBJECT('max_words', 5, 'safe_bottom_percent', 18, 'highlight_spoken_word', TRUE));

INSERT INTO render_presets (render_preset_id, workspace_id, name, width_px, height_px, frame_rate, video_codec, audio_codec, bitrate_kbps, renderer_config)
VALUES (1, 1, 'Vertical preview 720p', 720, 1280, 30.000, 'libx264', 'aac', 2500,
        JSON_OBJECT('pixel_format', 'yuv420p', 'movflags', 'faststart', 'version', 'vertical-720x1280-h264-v1'));

INSERT INTO ai_models (model_key, display_name, capability) VALUES
  ('faster-whisper', 'Faster Whisper', 'speech'),
  ('qwen3-vl-local', 'Qwen3 VL local', 'multimodal'),
  ('cliprank-rules', 'ClipRank rule baseline', 'ranking');

INSERT INTO ai_model_versions (ai_model_id, version_label, artifact_uri, status)
SELECT ai_model_id, 'tiny.en-local-v1', 'faster-whisper:tiny.en', 'retired'
FROM ai_models WHERE model_key = 'faster-whisper';
INSERT INTO ai_model_versions (ai_model_id, version_label, artifact_uri, status)
SELECT ai_model_id, 'small.en-local-v1', 'faster-whisper:small.en', 'production'
FROM ai_models WHERE model_key = 'faster-whisper';
INSERT INTO ai_model_versions (ai_model_id, version_label, artifact_uri, status)
SELECT ai_model_id, 'qwen3-vl:2b-instruct-local-v1', 'ollama:qwen3-vl:2b-instruct', 'production'
FROM ai_models WHERE model_key = 'qwen3-vl-local';
INSERT INTO ai_model_versions (ai_model_id, version_label, artifact_uri, status)
SELECT ai_model_id, 'rules-v1', 'builtin:cliprank-rules-v1', 'production'
FROM ai_models WHERE model_key = 'cliprank-rules';

INSERT INTO system_policies (policy_key, display_name, policy_scope)
VALUES ('grounded-clip-generation', 'Grounded clip generation', 'generation');
INSERT INTO policy_versions (system_policy_id, version_label, schema_version, policy_config)
SELECT system_policy_id, 'local-v1', 'candidate-v1',
       JSON_OBJECT('max_candidates', 6, 'clamp_timestamps', TRUE, 'require_source_evidence', TRUE)
FROM system_policies WHERE policy_key = 'grounded-clip-generation';
