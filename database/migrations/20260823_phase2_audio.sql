USE clip_saas;

CREATE TABLE IF NOT EXISTS edit_audio_tracks (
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
