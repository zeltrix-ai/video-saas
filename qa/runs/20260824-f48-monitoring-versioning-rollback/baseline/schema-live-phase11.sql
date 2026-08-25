
/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `ai_model_versions` (
  `ai_model_version_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `ai_model_id` bigint(20) unsigned NOT NULL,
  `version_label` varchar(80) NOT NULL,
  `artifact_uri` varchar(1024) DEFAULT NULL,
  `checksum_sha256` char(64) DEFAULT NULL,
  `status` enum('draft','evaluation','canary','production','retired','rejected') NOT NULL DEFAULT 'draft',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`ai_model_version_id`),
  UNIQUE KEY `uq_model_version` (`ai_model_id`,`version_label`),
  CONSTRAINT `fk_model_version_model` FOREIGN KEY (`ai_model_id`) REFERENCES `ai_models` (`ai_model_id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `ai_models` (
  `ai_model_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `model_key` varchar(80) NOT NULL,
  `display_name` varchar(120) NOT NULL,
  `capability` enum('language','speech','vision','ranking','audio','multimodal') NOT NULL,
  PRIMARY KEY (`ai_model_id`),
  UNIQUE KEY `model_key` (`model_key`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `analysis_runs` (
  `analysis_run_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
  `analysis_type_id` smallint(5) unsigned NOT NULL,
  `ai_model_version_id` bigint(20) unsigned DEFAULT NULL,
  `policy_version_id` bigint(20) unsigned DEFAULT NULL,
  `schema_version` varchar(32) NOT NULL,
  `status` enum('queued','running','succeeded','failed') NOT NULL DEFAULT 'queued',
  `started_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`analysis_run_id`),
  UNIQUE KEY `uq_analysis_job_type` (`processing_job_id`,`analysis_type_id`),
  KEY `fk_analysis_project` (`project_id`),
  KEY `fk_analysis_type` (`analysis_type_id`),
  KEY `fk_analysis_model_version` (`ai_model_version_id`),
  KEY `fk_analysis_policy_version` (`policy_version_id`),
  KEY `ix_analysis_video_type` (`video_id`,`analysis_type_id`,`status`),
  KEY `fk_analysis_video_project` (`video_id`,`project_id`),
  CONSTRAINT `fk_analysis_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_analysis_model_version` FOREIGN KEY (`ai_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_analysis_policy_version` FOREIGN KEY (`policy_version_id`) REFERENCES `policy_versions` (`policy_version_id`),
  CONSTRAINT `fk_analysis_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_analysis_type` FOREIGN KEY (`analysis_type_id`) REFERENCES `analysis_types` (`analysis_type_id`),
  CONSTRAINT `fk_analysis_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=195 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `analysis_types` (
  `analysis_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `type_key` varchar(48) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`analysis_type_id`),
  UNIQUE KEY `type_key` (`type_key`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `approval_requests` (
  `approval_request_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `reviewer_user_id` bigint(20) unsigned NOT NULL,
  `status` enum('pending','approved','changes_requested','cancelled') NOT NULL DEFAULT 'pending',
  `requested_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `decided_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`approval_request_id`),
  KEY `fk_approval_project` (`project_id`),
  KEY `fk_approval_requester` (`requested_by_user_id`),
  KEY `fk_approval_reviewer` (`reviewer_user_id`),
  CONSTRAINT `fk_approval_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_approval_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_approval_reviewer` FOREIGN KEY (`reviewer_user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `asset_kinds` (
  `asset_kind_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `kind_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`asset_kind_id`),
  UNIQUE KEY `kind_key` (`kind_key`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `asset_roles` (
  `asset_role_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `role_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`asset_role_id`),
  UNIQUE KEY `role_key` (`role_key`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `audio_events` (
  `audio_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `analysis_run_id` bigint(20) unsigned NOT NULL,
  `event_kind` varchar(48) NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `confidence` decimal(6,5) DEFAULT NULL,
  `intensity` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`audio_event_id`),
  KEY `fk_audio_event_analysis` (`analysis_run_id`),
  CONSTRAINT `fk_audio_event_analysis` FOREIGN KEY (`analysis_run_id`) REFERENCES `analysis_runs` (`analysis_run_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_audio_event_time` CHECK (`end_ms` >= `start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `batch_generation_items` (
  `batch_generation_request_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned NOT NULL,
  `sequence_no` smallint(5) unsigned NOT NULL,
  `processing_job_id` bigint(20) unsigned NOT NULL,
  `generation_run_id` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`batch_generation_request_id`,`video_id`),
  UNIQUE KEY `uq_batch_item_sequence` (`batch_generation_request_id`,`sequence_no`),
  UNIQUE KEY `uq_batch_item_job` (`processing_job_id`),
  UNIQUE KEY `uq_batch_item_generation` (`generation_run_id`),
  KEY `fk_batch_item_batch` (`batch_generation_request_id`,`project_id`),
  KEY `fk_batch_item_video` (`video_id`,`project_id`),
  CONSTRAINT `fk_batch_item_batch` FOREIGN KEY (`batch_generation_request_id`, `project_id`) REFERENCES `batch_generation_requests` (`batch_generation_request_id`, `project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_batch_item_generation` FOREIGN KEY (`generation_run_id`) REFERENCES `generation_runs` (`generation_run_id`),
  CONSTRAINT `fk_batch_item_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`),
  CONSTRAINT `fk_batch_item_video` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `batch_generation_requests` (
  `batch_generation_request_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned NOT NULL,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `request_id` varchar(64) NOT NULL,
  `project_videos_revision` bigint(20) unsigned NOT NULL,
  `status` enum('queued','running','succeeded','partial','failed','cancelled') NOT NULL DEFAULT 'queued',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`batch_generation_request_id`),
  UNIQUE KEY `uq_batch_request` (`requested_by_user_id`,`request_id`),
  UNIQUE KEY `uq_batch_project` (`batch_generation_request_id`,`project_id`),
  KEY `fk_batch_workspace` (`workspace_id`),
  KEY `fk_batch_project` (`project_id`),
  CONSTRAINT `fk_batch_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_batch_user` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_batch_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `beat_events` (
  `beat_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `music_analysis_id` bigint(20) unsigned NOT NULL,
  `beat_no` int(10) unsigned NOT NULL,
  `at_ms` bigint(20) unsigned NOT NULL,
  `bar_no` int(10) unsigned DEFAULT NULL,
  `beat_in_bar` smallint(5) unsigned DEFAULT NULL,
  `strength` decimal(6,5) DEFAULT NULL,
  `is_downbeat` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`beat_event_id`),
  UNIQUE KEY `uq_music_beat` (`music_analysis_id`,`beat_no`),
  CONSTRAINT `fk_beat_music_analysis` FOREIGN KEY (`music_analysis_id`) REFERENCES `music_analyses` (`music_analysis_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=291 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `beat_sync_events` (
  `beat_sync_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `beat_sync_plan_id` bigint(20) unsigned NOT NULL,
  `beat_event_id` bigint(20) unsigned DEFAULT NULL,
  `effect_type_id` smallint(5) unsigned NOT NULL,
  `at_ms` bigint(20) unsigned NOT NULL,
  `decision` enum('apply','skip','shift') NOT NULL,
  `shifted_to_ms` bigint(20) unsigned DEFAULT NULL,
  `decision_reason` varchar(500) NOT NULL,
  PRIMARY KEY (`beat_sync_event_id`),
  UNIQUE KEY `uq_beat_plan_event_effect` (`beat_sync_plan_id`,`beat_event_id`,`effect_type_id`),
  KEY `fk_beat_sync_event_beat` (`beat_event_id`),
  KEY `fk_beat_sync_event_effect` (`effect_type_id`),
  CONSTRAINT `fk_beat_sync_event_beat` FOREIGN KEY (`beat_event_id`) REFERENCES `beat_events` (`beat_event_id`),
  CONSTRAINT `fk_beat_sync_event_effect` FOREIGN KEY (`effect_type_id`) REFERENCES `effect_types` (`effect_type_id`),
  CONSTRAINT `fk_beat_sync_event_plan` FOREIGN KEY (`beat_sync_plan_id`) REFERENCES `beat_sync_plans` (`beat_sync_plan_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `beat_sync_feedback` (
  `feedback_event_id` bigint(20) unsigned NOT NULL,
  `beat_sync_event_id` bigint(20) unsigned NOT NULL,
  `action` enum('kept','removed','shifted','changed_effect') NOT NULL,
  `user_preferred_at_ms` bigint(20) unsigned DEFAULT NULL,
  `preferred_effect_type_id` smallint(5) unsigned DEFAULT NULL,
  PRIMARY KEY (`feedback_event_id`),
  KEY `fk_beat_feedback_sync_event` (`beat_sync_event_id`),
  KEY `fk_beat_feedback_effect` (`preferred_effect_type_id`),
  CONSTRAINT `fk_beat_feedback_effect` FOREIGN KEY (`preferred_effect_type_id`) REFERENCES `effect_types` (`effect_type_id`),
  CONSTRAINT `fk_beat_feedback_event` FOREIGN KEY (`feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_beat_feedback_sync_event` FOREIGN KEY (`beat_sync_event_id`) REFERENCES `beat_sync_events` (`beat_sync_event_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `beat_sync_plans` (
  `beat_sync_plan_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `music_analysis_id` bigint(20) unsigned NOT NULL,
  `policy_version_id` bigint(20) unsigned DEFAULT NULL,
  `intensity` enum('subtle','balanced','high') NOT NULL DEFAULT 'balanced',
  `min_shot_duration_ms` int(10) unsigned NOT NULL DEFAULT 700,
  `max_transitions_per_10s` smallint(5) unsigned NOT NULL DEFAULT 3,
  `protect_speech` tinyint(1) NOT NULL DEFAULT 1,
  `protect_caption_readability` tinyint(1) NOT NULL DEFAULT 1,
  `status` enum('draft','validated','applied','rejected') NOT NULL DEFAULT 'draft',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`beat_sync_plan_id`),
  KEY `fk_beat_plan_version` (`edit_version_id`),
  KEY `fk_beat_plan_music` (`music_analysis_id`),
  KEY `fk_beat_plan_policy` (`policy_version_id`),
  CONSTRAINT `fk_beat_plan_music` FOREIGN KEY (`music_analysis_id`) REFERENCES `music_analyses` (`music_analysis_id`),
  CONSTRAINT `fk_beat_plan_policy` FOREIGN KEY (`policy_version_id`) REFERENCES `policy_versions` (`policy_version_id`),
  CONSTRAINT `fk_beat_plan_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `brand_assets` (
  `brand_kit_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `brand_asset_role` enum('logo','font','intro','outro','watermark') NOT NULL,
  PRIMARY KEY (`brand_kit_id`,`media_asset_id`,`brand_asset_role`),
  KEY `fk_brand_asset_media` (`media_asset_id`),
  CONSTRAINT `fk_brand_asset_kit` FOREIGN KEY (`brand_kit_id`) REFERENCES `brand_kits` (`brand_kit_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_brand_asset_media` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `brand_kits` (
  `brand_kit_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `name` varchar(120) NOT NULL,
  `primary_color` char(7) DEFAULT NULL,
  `secondary_color` char(7) DEFAULT NULL,
  `accent_color` char(7) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`brand_kit_id`),
  UNIQUE KEY `uq_workspace_brand` (`workspace_id`,`name`),
  CONSTRAINT `fk_brand_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `campaign_guidelines` (
  `campaign_guideline_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `current_guideline_version_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`campaign_guideline_id`),
  UNIQUE KEY `project_id` (`project_id`),
  UNIQUE KEY `uq_campaign_current_version` (`current_guideline_version_id`,`campaign_guideline_id`),
  CONSTRAINT `fk_campaign_current_version` FOREIGN KEY (`current_guideline_version_id`, `campaign_guideline_id`) REFERENCES `guideline_versions` (`guideline_version_id`, `campaign_guideline_id`),
  CONSTRAINT `fk_campaign_guideline_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=32 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `candidate_feedback` (
  `feedback_event_id` bigint(20) unsigned NOT NULL,
  `clip_candidate_id` bigint(20) unsigned NOT NULL,
  `action` enum('viewed','selected','liked','disliked','rejected','exported') NOT NULL,
  PRIMARY KEY (`feedback_event_id`),
  KEY `fk_candidate_feedback_candidate` (`clip_candidate_id`),
  CONSTRAINT `fk_candidate_feedback_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_candidate_feedback_event` FOREIGN KEY (`feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `candidate_hooks` (
  `candidate_hook_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `clip_candidate_id` bigint(20) unsigned NOT NULL,
  `hook_family_id` bigint(20) unsigned DEFAULT NULL,
  `hook_text` varchar(500) NOT NULL,
  `is_spoken_source` tinyint(1) NOT NULL DEFAULT 0,
  `is_selected` tinyint(1) NOT NULL DEFAULT 0,
  `truthfulness_notes` varchar(1000) DEFAULT NULL,
  `reasoning` varchar(1000) DEFAULT NULL,
  PRIMARY KEY (`candidate_hook_id`),
  KEY `fk_candidate_hook_candidate` (`clip_candidate_id`),
  KEY `fk_candidate_hook_family` (`hook_family_id`),
  CONSTRAINT `fk_candidate_hook_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_candidate_hook_family` FOREIGN KEY (`hook_family_id`) REFERENCES `hook_families` (`hook_family_id`)
) ENGINE=InnoDB AUTO_INCREMENT=78 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `candidate_scores` (
  `clip_candidate_id` bigint(20) unsigned NOT NULL,
  `score_type_id` smallint(5) unsigned NOT NULL,
  `score_value` decimal(6,3) NOT NULL,
  `weight_value` decimal(6,3) NOT NULL,
  `reasoning` varchar(1000) DEFAULT NULL,
  PRIMARY KEY (`clip_candidate_id`,`score_type_id`),
  KEY `fk_candidate_score_type` (`score_type_id`),
  CONSTRAINT `fk_candidate_score_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_candidate_score_type` FOREIGN KEY (`score_type_id`) REFERENCES `score_types` (`score_type_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `caption_cues` (
  `caption_cue_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `caption_track_id` bigint(20) unsigned NOT NULL,
  `sequence_no` int(10) unsigned NOT NULL,
  `source_transcript_segment_id` bigint(20) unsigned DEFAULT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `cue_text` varchar(1000) NOT NULL,
  `confidence` decimal(6,5) DEFAULT NULL,
  `emphasized_words` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`emphasized_words`)),
  PRIMARY KEY (`caption_cue_id`),
  UNIQUE KEY `uq_caption_cue_sequence` (`caption_track_id`,`sequence_no`),
  KEY `fk_caption_cue_segment` (`source_transcript_segment_id`),
  CONSTRAINT `fk_caption_cue_segment` FOREIGN KEY (`source_transcript_segment_id`) REFERENCES `transcript_segments` (`transcript_segment_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_caption_cue_track` FOREIGN KEY (`caption_track_id`) REFERENCES `caption_tracks` (`caption_track_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_caption_cue_time` CHECK (`end_ms` > `start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=83 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `caption_feedback` (
  `feedback_event_id` bigint(20) unsigned NOT NULL,
  `caption_cue_id` bigint(20) unsigned NOT NULL,
  `original_text` varchar(1000) NOT NULL,
  `corrected_text` varchar(1000) NOT NULL,
  `timing_changed` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`feedback_event_id`),
  KEY `fk_caption_feedback_cue` (`caption_cue_id`),
  CONSTRAINT `fk_caption_feedback_cue` FOREIGN KEY (`caption_cue_id`) REFERENCES `caption_cues` (`caption_cue_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_caption_feedback_event` FOREIGN KEY (`feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `caption_styles` (
  `caption_style_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `name` varchar(120) NOT NULL,
  `style_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`style_config`)),
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`caption_style_id`),
  UNIQUE KEY `uq_workspace_caption_style` (`workspace_id`,`name`),
  CONSTRAINT `fk_caption_style_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `caption_tracks` (
  `caption_track_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `caption_style_id` bigint(20) unsigned DEFAULT NULL,
  `language_code` varchar(16) NOT NULL,
  `name` varchar(100) NOT NULL,
  `is_burned_in` tinyint(1) NOT NULL DEFAULT 1,
  `placement` enum('auto','top','bottom') NOT NULL DEFAULT 'auto',
  `source_text_policy` enum('auto','always') NOT NULL DEFAULT 'auto',
  `source_text_detected` tinyint(1) NOT NULL DEFAULT 0,
  `rendered_in_output` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`caption_track_id`),
  KEY `fk_caption_track_version` (`edit_version_id`),
  KEY `fk_caption_track_style` (`caption_style_id`),
  CONSTRAINT `fk_caption_track_style` FOREIGN KEY (`caption_style_id`) REFERENCES `caption_styles` (`caption_style_id`),
  CONSTRAINT `fk_caption_track_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `clip_candidates` (
  `clip_candidate_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `generation_run_id` bigint(20) unsigned NOT NULL,
  `rank_no` smallint(5) unsigned NOT NULL,
  `title` varchar(180) NOT NULL,
  `summary` varchar(600) DEFAULT NULL,
  `duration_ms` bigint(20) unsigned NOT NULL,
  `overall_score` decimal(6,3) NOT NULL,
  `status` enum('proposed','selected','rejected','editing','exported') NOT NULL DEFAULT 'proposed',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`clip_candidate_id`),
  UNIQUE KEY `uq_candidate_rank` (`generation_run_id`,`rank_no`),
  CONSTRAINT `fk_candidate_generation` FOREIGN KEY (`generation_run_id`) REFERENCES `generation_runs` (`generation_run_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=69 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `clip_source_segments` (
  `clip_source_segment_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `clip_candidate_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `sequence_no` smallint(5) unsigned NOT NULL,
  `source_start_ms` bigint(20) unsigned NOT NULL,
  `source_end_ms` bigint(20) unsigned NOT NULL,
  `output_start_ms` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`clip_source_segment_id`),
  UNIQUE KEY `uq_candidate_segment_sequence` (`clip_candidate_id`,`sequence_no`),
  KEY `fk_source_segment_asset` (`media_asset_id`),
  CONSTRAINT `fk_source_segment_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_source_segment_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_source_segment_time` CHECK (`source_end_ms` > `source_start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=69 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `data_consents` (
  `data_consent_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `purpose_key` varchar(64) NOT NULL,
  `consent_version` varchar(32) NOT NULL,
  `decision` enum('granted','denied','withdrawn') NOT NULL,
  `decided_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `supersedes_consent_id` bigint(20) unsigned DEFAULT NULL,
  PRIMARY KEY (`data_consent_id`),
  KEY `fk_data_consent_supersedes` (`supersedes_consent_id`),
  KEY `ix_consent_current` (`user_id`,`purpose_key`,`decided_at`),
  CONSTRAINT `fk_data_consent_supersedes` FOREIGN KEY (`supersedes_consent_id`) REFERENCES `data_consents` (`data_consent_id`),
  CONSTRAINT `fk_data_consent_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `data_provenance` (
  `data_provenance_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `feedback_event_id` bigint(20) unsigned NOT NULL,
  `training_consent_id` bigint(20) unsigned DEFAULT NULL,
  `origin_asset_id` bigint(20) unsigned DEFAULT NULL,
  `collection_purpose` varchar(120) NOT NULL,
  `retention_until` datetime(3) DEFAULT NULL,
  `contains_personal_data` tinyint(1) NOT NULL DEFAULT 0,
  `redaction_status` enum('not_required','pending','complete','failed') NOT NULL DEFAULT 'not_required',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`data_provenance_id`),
  UNIQUE KEY `feedback_event_id` (`feedback_event_id`),
  KEY `fk_provenance_consent` (`training_consent_id`),
  KEY `fk_provenance_asset` (`origin_asset_id`),
  CONSTRAINT `fk_provenance_asset` FOREIGN KEY (`origin_asset_id`) REFERENCES `media_assets` (`media_asset_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_provenance_consent` FOREIGN KEY (`training_consent_id`) REFERENCES `training_consents` (`training_consent_id`),
  CONSTRAINT `fk_provenance_feedback` FOREIGN KEY (`feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `dataset_examples` (
  `dataset_id` bigint(20) unsigned NOT NULL,
  `training_example_id` bigint(20) unsigned NOT NULL,
  `split_kind` enum('train','validation','test','safety','holdout') NOT NULL,
  `included_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`dataset_id`,`training_example_id`),
  KEY `fk_dataset_example_example` (`training_example_id`),
  CONSTRAINT `fk_dataset_example_dataset` FOREIGN KEY (`dataset_id`) REFERENCES `datasets` (`dataset_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_dataset_example_example` FOREIGN KEY (`training_example_id`) REFERENCES `training_examples` (`training_example_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `datasets` (
  `dataset_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `dataset_key` varchar(100) NOT NULL,
  `version_label` varchar(80) NOT NULL,
  `task_type` enum('ranking','hook_selection','boundary','caption','reframe','beat_sync','niche') NOT NULL,
  `status` enum('draft','frozen','retired') NOT NULL DEFAULT 'draft',
  `manifest_sha256` char(64) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `frozen_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`dataset_id`),
  UNIQUE KEY `uq_dataset_version` (`dataset_key`,`version_label`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `deletion_requests` (
  `deletion_request_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `request_scope` enum('project','media','feedback','training','personalization','account') NOT NULL,
  `project_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('requested','verified','processing','completed','partially_completed','rejected') NOT NULL DEFAULT 'requested',
  `requested_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `completed_at` datetime(3) DEFAULT NULL,
  `outcome_notes` text DEFAULT NULL,
  PRIMARY KEY (`deletion_request_id`),
  KEY `fk_deletion_user` (`user_id`),
  KEY `fk_deletion_project` (`project_id`),
  CONSTRAINT `fk_deletion_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_deletion_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_audio_tracks` (
  `edit_audio_track_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `track_role` enum('music','voiceover','effect') NOT NULL DEFAULT 'music',
  `output_start_ms` bigint(20) unsigned NOT NULL DEFAULT 0,
  `source_start_ms` bigint(20) unsigned NOT NULL DEFAULT 0,
  `source_end_ms` bigint(20) unsigned DEFAULT NULL,
  `mix_percent` decimal(5,2) NOT NULL DEFAULT 20.00,
  `speech_ducking_enabled` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`edit_audio_track_id`),
  UNIQUE KEY `uq_edit_audio_role` (`edit_version_id`,`track_role`),
  KEY `fk_edit_audio_asset` (`media_asset_id`),
  CONSTRAINT `fk_edit_audio_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_edit_audio_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_edit_audio_bounds` CHECK (`source_end_ms` is null or `source_end_ms` > `source_start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_drafts` (
  `edit_draft_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `base_edit_version_id` bigint(20) unsigned NOT NULL,
  `draft_schema_version` varchar(48) NOT NULL DEFAULT 'edit-draft.v1',
  `state_snapshot` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`state_snapshot`)),
  `revision` bigint(20) unsigned NOT NULL DEFAULT 1,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`edit_draft_id`),
  UNIQUE KEY `uq_edit_draft_actor` (`edit_id`,`user_id`),
  KEY `fk_edit_draft_user` (`user_id`),
  KEY `fk_edit_draft_base` (`base_edit_version_id`,`edit_id`),
  CONSTRAINT `fk_edit_draft_base` FOREIGN KEY (`base_edit_version_id`, `edit_id`) REFERENCES `edit_versions` (`edit_version_id`, `edit_id`),
  CONSTRAINT `fk_edit_draft_edit` FOREIGN KEY (`edit_id`) REFERENCES `edits` (`edit_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_edit_draft_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_edit_draft_state_json` CHECK (json_valid(`state_snapshot`))
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_effects` (
  `edit_effect_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `effect_type_id` smallint(5) unsigned NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `intensity` decimal(6,5) DEFAULT NULL,
  `effect_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`effect_config`)),
  `source` enum('ai','user','template') NOT NULL,
  PRIMARY KEY (`edit_effect_id`),
  KEY `fk_edit_effect_version` (`edit_version_id`),
  KEY `fk_edit_effect_type` (`effect_type_id`),
  CONSTRAINT `fk_edit_effect_type` FOREIGN KEY (`effect_type_id`) REFERENCES `effect_types` (`effect_type_id`),
  CONSTRAINT `fk_edit_effect_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_edit_effect_time` CHECK (`end_ms` >= `start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_feedback` (
  `feedback_event_id` bigint(20) unsigned NOT NULL,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `changed_field` varchar(80) NOT NULL,
  `before_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`before_value`)),
  `after_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`after_value`)),
  PRIMARY KEY (`feedback_event_id`),
  KEY `fk_edit_feedback_version` (`edit_version_id`),
  CONSTRAINT `fk_edit_feedback_event` FOREIGN KEY (`feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_edit_feedback_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_segments` (
  `edit_segment_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `sequence_no` smallint(5) unsigned NOT NULL,
  `source_start_ms` bigint(20) unsigned NOT NULL,
  `source_end_ms` bigint(20) unsigned NOT NULL,
  `output_start_ms` bigint(20) unsigned NOT NULL,
  `playback_rate` decimal(6,3) NOT NULL DEFAULT 1.000,
  `audio_enabled` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`edit_segment_id`),
  UNIQUE KEY `uq_edit_segment_sequence` (`edit_version_id`,`sequence_no`),
  KEY `fk_edit_segment_asset` (`media_asset_id`),
  CONSTRAINT `fk_edit_segment_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_edit_segment_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_edit_segment_time` CHECK (`source_end_ms` > `source_start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=112 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_version_qa_references` (
  `edit_version_qa_reference_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `reference_type` enum('processing_job','render_job','render_output','quality_result','compliance_result','repair_attempt') NOT NULL,
  `reference_id` bigint(20) unsigned NOT NULL,
  `recorded_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `reference_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`reference_data`)),
  `recorded_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`edit_version_qa_reference_id`),
  UNIQUE KEY `uq_edit_version_qa_reference` (`edit_version_id`,`reference_type`,`reference_id`),
  KEY `fk_edit_version_qa_user` (`recorded_by_user_id`),
  CONSTRAINT `fk_edit_version_qa_user` FOREIGN KEY (`recorded_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_edit_version_qa_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_edit_version_qa_data` CHECK (`reference_data` is null or json_valid(`reference_data`))
) ENGINE=InnoDB AUTO_INCREMENT=86 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_versions` (
  `edit_version_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_id` bigint(20) unsigned NOT NULL,
  `parent_edit_version_id` bigint(20) unsigned DEFAULT NULL,
  `restored_from_edit_version_id` bigint(20) unsigned DEFAULT NULL,
  `version_no` int(10) unsigned NOT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `actor_type` enum('user','system','request') NOT NULL DEFAULT 'user',
  `source_kind` enum('manual','chat','regeneration','repair','undo','restore') NOT NULL DEFAULT 'regeneration',
  `request_source` varchar(80) NOT NULL DEFAULT 'legacy:migrated',
  `request_id` varchar(64) NOT NULL,
  `action_key` varchar(80) NOT NULL DEFAULT 'legacy_import',
  `instruction_text` text DEFAULT NULL,
  `context_schema_version` varchar(48) NOT NULL DEFAULT 'context-envelope.v1',
  `workspace_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned NOT NULL,
  `clip_candidate_id` bigint(20) unsigned DEFAULT NULL,
  `guideline_version_id` bigint(20) unsigned DEFAULT NULL,
  `chat_scope_key` varchar(64) DEFAULT NULL,
  `generation_run_id` bigint(20) unsigned DEFAULT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
  `release_snapshot_id` bigint(20) unsigned DEFAULT NULL,
  `project_defaults_revision` bigint(20) unsigned DEFAULT NULL,
  `policy_version_id` bigint(20) unsigned DEFAULT NULL,
  `state_schema_version` varchar(48) NOT NULL DEFAULT 'edit-state.v1',
  `state_snapshot` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`state_snapshot`)),
  `affected_properties` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`affected_properties`)),
  `preserved_properties` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`preserved_properties`)),
  `locks_snapshot` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`locks_snapshot`)),
  `component_versions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`component_versions`)),
  `version_checksum` char(64) NOT NULL,
  `change_summary` varchar(500) DEFAULT NULL,
  `duration_ms` bigint(20) unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`edit_version_id`),
  UNIQUE KEY `uq_edit_version` (`edit_id`,`version_no`),
  UNIQUE KEY `uq_edit_version_request` (`edit_id`,`request_id`),
  UNIQUE KEY `uq_edit_version_identity` (`edit_version_id`,`edit_id`),
  KEY `fk_edit_version_creator` (`created_by_user_id`),
  KEY `fk_edit_version_parent` (`parent_edit_version_id`,`edit_id`),
  KEY `fk_edit_version_restored` (`restored_from_edit_version_id`,`edit_id`),
  KEY `fk_edit_version_workspace` (`workspace_id`),
  KEY `fk_edit_version_project` (`project_id`),
  KEY `fk_edit_version_video_project` (`video_id`,`project_id`),
  KEY `fk_edit_version_candidate` (`clip_candidate_id`),
  KEY `fk_edit_version_guideline_project` (`guideline_version_id`,`project_id`),
  KEY `fk_edit_version_generation` (`generation_run_id`),
  KEY `fk_edit_version_job` (`processing_job_id`),
  KEY `fk_edit_version_policy` (`policy_version_id`),
  KEY `fk_edit_version_release_snapshot` (`release_snapshot_id`),
  CONSTRAINT `fk_edit_version_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_edit_version_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_edit_version_edit` FOREIGN KEY (`edit_id`) REFERENCES `edits` (`edit_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_edit_version_generation` FOREIGN KEY (`generation_run_id`) REFERENCES `generation_runs` (`generation_run_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_edit_version_guideline_project` FOREIGN KEY (`guideline_version_id`, `project_id`) REFERENCES `guideline_versions` (`guideline_version_id`, `project_id`),
  CONSTRAINT `fk_edit_version_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_edit_version_parent` FOREIGN KEY (`parent_edit_version_id`, `edit_id`) REFERENCES `edit_versions` (`edit_version_id`, `edit_id`),
  CONSTRAINT `fk_edit_version_policy` FOREIGN KEY (`policy_version_id`) REFERENCES `policy_versions` (`policy_version_id`),
  CONSTRAINT `fk_edit_version_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`),
  CONSTRAINT `fk_edit_version_release_snapshot` FOREIGN KEY (`release_snapshot_id`) REFERENCES `release_snapshots` (`release_snapshot_id`),
  CONSTRAINT `fk_edit_version_restored` FOREIGN KEY (`restored_from_edit_version_id`, `edit_id`) REFERENCES `edit_versions` (`edit_version_id`, `edit_id`),
  CONSTRAINT `fk_edit_version_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`),
  CONSTRAINT `fk_edit_version_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`),
  CONSTRAINT `ck_edit_version_state_json` CHECK (json_valid(`state_snapshot`) and json_valid(`affected_properties`) and json_valid(`preserved_properties`) and json_valid(`locks_snapshot`) and json_valid(`component_versions`))
) ENGINE=InnoDB AUTO_INCREMENT=112 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_edit_versions_immutable
BEFORE UPDATE ON edit_versions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Committed edit versions are immutable' */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edits` (
  `edit_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `clip_candidate_id` bigint(20) unsigned DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `name` varchar(180) NOT NULL,
  `current_edit_version_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`edit_id`),
  KEY `fk_edit_project` (`project_id`),
  KEY `fk_edit_candidate` (`clip_candidate_id`),
  KEY `fk_edit_creator` (`created_by_user_id`),
  KEY `ix_edit_video` (`video_id`,`created_at`),
  KEY `fk_edit_video_project` (`video_id`,`project_id`),
  KEY `fk_edit_current_version` (`current_edit_version_id`,`edit_id`),
  CONSTRAINT `fk_edit_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_edit_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_edit_current_version` FOREIGN KEY (`current_edit_version_id`, `edit_id`) REFERENCES `edit_versions` (`edit_version_id`, `edit_id`),
  CONSTRAINT `fk_edit_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_edit_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=69 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `effect_types` (
  `effect_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `effect_key` varchar(48) NOT NULL,
  `display_name` varchar(100) NOT NULL,
  `effect_scope` enum('video','audio','caption','transition','overlay') NOT NULL,
  PRIMARY KEY (`effect_type_id`),
  UNIQUE KEY `effect_key` (`effect_key`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `evaluation_runs` (
  `evaluation_run_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `training_run_id` bigint(20) unsigned NOT NULL,
  `evaluation_dataset_id` bigint(20) unsigned NOT NULL,
  `metric_key` varchar(80) NOT NULL,
  `metric_value` decimal(12,6) NOT NULL,
  `threshold_value` decimal(12,6) DEFAULT NULL,
  `passed` tinyint(1) NOT NULL,
  `evaluated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`evaluation_run_id`),
  UNIQUE KEY `uq_training_evaluation_metric` (`training_run_id`,`evaluation_dataset_id`,`metric_key`),
  KEY `fk_evaluation_dataset` (`evaluation_dataset_id`),
  CONSTRAINT `fk_evaluation_dataset` FOREIGN KEY (`evaluation_dataset_id`) REFERENCES `datasets` (`dataset_id`),
  CONSTRAINT `fk_evaluation_training_run` FOREIGN KEY (`training_run_id`) REFERENCES `training_runs` (`training_run_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `feedback_events` (
  `feedback_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned NOT NULL,
  `feedback_type_id` smallint(5) unsigned NOT NULL,
  `source_surface` varchar(64) NOT NULL,
  `client_event_id` char(36) NOT NULL,
  `note_text` varchar(2000) DEFAULT NULL,
  `occurred_at` datetime(3) NOT NULL,
  `received_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`feedback_event_id`),
  UNIQUE KEY `uq_feedback_client_event` (`user_id`,`client_event_id`),
  KEY `fk_feedback_project` (`project_id`),
  KEY `fk_feedback_type` (`feedback_type_id`),
  KEY `ix_feedback_user_time` (`user_id`,`occurred_at`),
  CONSTRAINT `fk_feedback_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_feedback_type` FOREIGN KEY (`feedback_type_id`) REFERENCES `feedback_types` (`feedback_type_id`),
  CONSTRAINT `fk_feedback_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `feedback_types` (
  `feedback_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `type_key` varchar(48) NOT NULL,
  `display_name` varchar(100) NOT NULL,
  `polarity` enum('positive','negative','neutral','mixed') NOT NULL,
  PRIMARY KEY (`feedback_type_id`),
  UNIQUE KEY `type_key` (`type_key`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `folders` (
  `folder_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `parent_folder_id` bigint(20) unsigned DEFAULT NULL,
  `name` varchar(120) NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`folder_id`),
  UNIQUE KEY `uq_folder_parent_name` (`workspace_id`,`parent_folder_id`,`name`),
  KEY `fk_folder_parent` (`parent_folder_id`),
  CONSTRAINT `fk_folder_parent` FOREIGN KEY (`parent_folder_id`) REFERENCES `folders` (`folder_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_folder_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `generation_inputs` (
  `generation_run_id` bigint(20) unsigned NOT NULL,
  `target_platform` varchar(40) NOT NULL,
  `objective` varchar(120) NOT NULL,
  `requested_niche_id` bigint(20) unsigned DEFAULT NULL,
  `min_duration_ms` int(10) unsigned NOT NULL,
  `max_duration_ms` int(10) unsigned NOT NULL,
  `requested_candidate_count` smallint(5) unsigned NOT NULL DEFAULT 3,
  `clip_count_mode` enum('fixed','ai') NOT NULL DEFAULT 'fixed',
  `edit_intensity` enum('calm','balanced','energetic') NOT NULL DEFAULT 'balanced',
  `caption_style_id` bigint(20) unsigned DEFAULT NULL,
  `brand_kit_id` bigint(20) unsigned DEFAULT NULL,
  `music_asset_id` bigint(20) unsigned DEFAULT NULL,
  `music_mix_percent` decimal(5,2) DEFAULT NULL,
  `speech_ducking_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `allow_b_roll` tinyint(1) NOT NULL DEFAULT 1,
  `allow_generated_hooks` tinyint(1) NOT NULL DEFAULT 1,
  `additional_instructions` text DEFAULT NULL,
  PRIMARY KEY (`generation_run_id`),
  KEY `fk_generation_input_niche` (`requested_niche_id`),
  KEY `fk_generation_input_caption` (`caption_style_id`),
  KEY `fk_generation_input_brand` (`brand_kit_id`),
  KEY `fk_generation_input_music` (`music_asset_id`),
  CONSTRAINT `fk_generation_input_brand` FOREIGN KEY (`brand_kit_id`) REFERENCES `brand_kits` (`brand_kit_id`),
  CONSTRAINT `fk_generation_input_caption` FOREIGN KEY (`caption_style_id`) REFERENCES `caption_styles` (`caption_style_id`),
  CONSTRAINT `fk_generation_input_music` FOREIGN KEY (`music_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_generation_input_niche` FOREIGN KEY (`requested_niche_id`) REFERENCES `niches` (`niche_id`),
  CONSTRAINT `fk_generation_input_run` FOREIGN KEY (`generation_run_id`) REFERENCES `generation_runs` (`generation_run_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_generation_duration` CHECK (`max_duration_ms` >= `min_duration_ms`),
  CONSTRAINT `ck_generation_candidate_count` CHECK (`requested_candidate_count` between 1 and 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `generation_runs` (
  `generation_run_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
  `release_snapshot_id` bigint(20) unsigned DEFAULT NULL,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `ai_model_version_id` bigint(20) unsigned DEFAULT NULL,
  `ranking_model_version_id` bigint(20) unsigned DEFAULT NULL,
  `policy_version_id` bigint(20) unsigned DEFAULT NULL,
  `mode` enum('simple','advanced') NOT NULL DEFAULT 'simple',
  `schema_version` varchar(32) NOT NULL,
  `status` enum('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`generation_run_id`),
  KEY `fk_generation_project` (`project_id`),
  KEY `fk_generation_job` (`processing_job_id`),
  KEY `fk_generation_requester` (`requested_by_user_id`),
  KEY `fk_generation_model` (`ai_model_version_id`),
  KEY `fk_generation_ranker` (`ranking_model_version_id`),
  KEY `fk_generation_policy` (`policy_version_id`),
  KEY `ix_generation_video_status` (`video_id`,`status`,`generation_run_id`),
  KEY `fk_generation_video_project` (`video_id`,`project_id`),
  KEY `fk_generation_release_snapshot` (`release_snapshot_id`),
  CONSTRAINT `fk_generation_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_generation_model` FOREIGN KEY (`ai_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_generation_policy` FOREIGN KEY (`policy_version_id`) REFERENCES `policy_versions` (`policy_version_id`),
  CONSTRAINT `fk_generation_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_generation_ranker` FOREIGN KEY (`ranking_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_generation_release_snapshot` FOREIGN KEY (`release_snapshot_id`) REFERENCES `release_snapshots` (`release_snapshot_id`),
  CONSTRAINT `fk_generation_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_generation_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=69 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `generation_setting_snapshots` (
  `generation_run_id` bigint(20) unsigned NOT NULL,
  `schema_version` varchar(32) NOT NULL DEFAULT 'project-settings.v1',
  `project_defaults_revision` bigint(20) unsigned NOT NULL,
  `target_platform` varchar(40) NOT NULL,
  `target_platform_source` enum('project','video','request') NOT NULL,
  `objective` varchar(120) NOT NULL,
  `objective_source` enum('project','video','request') NOT NULL,
  `min_duration_ms` int(10) unsigned NOT NULL,
  `min_duration_ms_source` enum('project','video','request') NOT NULL,
  `max_duration_ms` int(10) unsigned NOT NULL,
  `max_duration_ms_source` enum('project','video','request') NOT NULL,
  `edit_intensity` enum('calm','balanced','energetic') NOT NULL,
  `edit_intensity_source` enum('project','video','request') NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`generation_run_id`),
  CONSTRAINT `fk_generation_settings_run` FOREIGN KEY (`generation_run_id`) REFERENCES `generation_runs` (`generation_run_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_generation_settings_duration` CHECK (`max_duration_ms` >= `min_duration_ms` and `min_duration_ms` between 1000 and 90000 and `max_duration_ms` between 1000 and 90000)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `guideline_ingest_requests` (
  `guideline_ingest_request_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned NOT NULL,
  `request_id` varchar(64) NOT NULL,
  `source_kind` enum('file','pasted_text') NOT NULL,
  `source_sha256` char(64) NOT NULL,
  `original_media_asset_id` bigint(20) unsigned DEFAULT NULL,
  `guideline_version_id` bigint(20) unsigned DEFAULT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('processing','completed','failed') NOT NULL DEFAULT 'processing',
  `error_code` varchar(80) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`guideline_ingest_request_id`),
  UNIQUE KEY `uq_guideline_ingest_request` (`requested_by_user_id`,`request_id`),
  KEY `fk_guideline_ingest_workspace` (`workspace_id`),
  KEY `fk_guideline_ingest_project` (`project_id`),
  KEY `fk_guideline_ingest_asset` (`original_media_asset_id`),
  KEY `fk_guideline_ingest_version` (`guideline_version_id`),
  KEY `fk_guideline_ingest_job` (`processing_job_id`),
  CONSTRAINT `fk_guideline_ingest_asset` FOREIGN KEY (`original_media_asset_id`) REFERENCES `media_assets` (`media_asset_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_guideline_ingest_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_guideline_ingest_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_guideline_ingest_user` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_guideline_ingest_version` FOREIGN KEY (`guideline_version_id`) REFERENCES `guideline_versions` (`guideline_version_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_guideline_ingest_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=206 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `guideline_versions` (
  `guideline_version_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `campaign_guideline_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned NOT NULL,
  `version_no` int(10) unsigned NOT NULL,
  `source_kind` enum('file','pasted_text') NOT NULL,
  `original_media_asset_id` bigint(20) unsigned DEFAULT NULL,
  `original_filename` varchar(255) NOT NULL,
  `document_type` enum('pdf','docx','txt','md','pasted_text') NOT NULL,
  `mime_type` varchar(127) NOT NULL,
  `byte_size` bigint(20) unsigned NOT NULL,
  `source_sha256` char(64) NOT NULL,
  `pasted_source_text` longtext DEFAULT NULL,
  `extracted_text` longtext DEFAULT NULL,
  `extracted_sha256` char(64) DEFAULT NULL,
  `parser_version` varchar(48) NOT NULL DEFAULT 'guideline-parser.v1',
  `content_trust` enum('untrusted') NOT NULL DEFAULT 'untrusted',
  `status` enum('queued','processing','draft','current','failed') NOT NULL DEFAULT 'queued',
  `uploaded_by_user_id` bigint(20) unsigned NOT NULL,
  `uploaded_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `processing_started_at` datetime(3) DEFAULT NULL,
  `processing_completed_at` datetime(3) DEFAULT NULL,
  `selected_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `selected_at` datetime(3) DEFAULT NULL,
  `error_code` varchar(80) DEFAULT NULL,
  `error_message` varchar(1000) DEFAULT NULL,
  PRIMARY KEY (`guideline_version_id`),
  UNIQUE KEY `uq_guideline_version_no` (`campaign_guideline_id`,`version_no`),
  UNIQUE KEY `uq_guideline_version_campaign` (`guideline_version_id`,`campaign_guideline_id`),
  UNIQUE KEY `uq_guideline_version_project` (`guideline_version_id`,`project_id`),
  KEY `fk_guideline_version_project` (`project_id`),
  KEY `fk_guideline_version_asset` (`original_media_asset_id`),
  KEY `fk_guideline_version_uploader` (`uploaded_by_user_id`),
  KEY `fk_guideline_version_selector` (`selected_by_user_id`),
  CONSTRAINT `fk_guideline_version_asset` FOREIGN KEY (`original_media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_guideline_version_center` FOREIGN KEY (`campaign_guideline_id`) REFERENCES `campaign_guidelines` (`campaign_guideline_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_guideline_version_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_guideline_version_selector` FOREIGN KEY (`selected_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_guideline_version_uploader` FOREIGN KEY (`uploaded_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `ck_guideline_source_payload` CHECK (`source_kind` = 'file' and `original_media_asset_id` is not null and `pasted_source_text` is null or `source_kind` = 'pasted_text' and `original_media_asset_id` is null and `pasted_source_text` is not null)
) ENGINE=InnoDB AUTO_INCREMENT=206 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `hook_families` (
  `hook_family_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `niche_id` bigint(20) unsigned DEFAULT NULL,
  `family_key` varchar(100) NOT NULL,
  `display_name` varchar(140) NOT NULL,
  `reasoning_principle` text NOT NULL,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`hook_family_id`),
  UNIQUE KEY `uq_hook_family_niche` (`niche_id`,`family_key`),
  CONSTRAINT `fk_hook_family_niche` FOREIGN KEY (`niche_id`) REFERENCES `niches` (`niche_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_attempts` (
  `job_attempt_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `processing_job_id` bigint(20) unsigned NOT NULL,
  `attempt_no` smallint(5) unsigned NOT NULL,
  `lease_token` char(64) NOT NULL,
  `worker_id` varchar(96) NOT NULL,
  `resumed_checkpoint` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`resumed_checkpoint`)),
  `started_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `heartbeat_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `finished_at` datetime(3) DEFAULT NULL,
  `outcome` enum('running','succeeded','failed','cancelled','interrupted','retry_scheduled','needs_review','dead_lettered') NOT NULL DEFAULT 'running',
  `error_code` varchar(80) DEFAULT NULL,
  `retry_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`job_attempt_id`),
  UNIQUE KEY `uq_job_attempt_no` (`processing_job_id`,`attempt_no`),
  UNIQUE KEY `uq_job_attempt_lease` (`processing_job_id`,`lease_token`),
  KEY `ix_job_attempt_worker` (`worker_id`,`started_at`),
  CONSTRAINT `fk_job_attempt_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=140 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_events` (
  `job_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `processing_job_id` bigint(20) unsigned NOT NULL,
  `event_no` int(10) unsigned NOT NULL,
  `event_type` varchar(48) NOT NULL,
  `from_status` varchar(32) DEFAULT NULL,
  `to_status` varchar(32) DEFAULT NULL,
  `from_stage` varchar(48) DEFAULT NULL,
  `to_stage` varchar(48) DEFAULT NULL,
  `progress_percent` decimal(5,2) DEFAULT NULL,
  `actor_type` enum('user','worker','system') NOT NULL,
  `actor_id` varchar(96) NOT NULL,
  `event_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`event_data`)),
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`job_event_id`),
  UNIQUE KEY `uq_job_event_no` (`processing_job_id`,`event_no`),
  KEY `ix_job_event_time` (`processing_job_id`,`created_at`),
  CONSTRAINT `fk_job_event_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=753 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_stage_policies` (
  `job_stage_policy_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `job_type_id` smallint(5) unsigned NOT NULL,
  `policy_version` varchar(48) NOT NULL,
  `stage_key` varchar(48) NOT NULL,
  `stage_order` smallint(5) unsigned NOT NULL,
  `completed_progress_percent` decimal(5,2) NOT NULL,
  `retry_safe` tinyint(1) NOT NULL,
  `checkpoint_key` varchar(64) NOT NULL,
  `timeout_seconds` int(10) unsigned NOT NULL,
  `max_attempts` tinyint(3) unsigned NOT NULL,
  `cancellation_mode` enum('cooperative','before_start_only','disabled') NOT NULL,
  `backoff_base_seconds` int(10) unsigned NOT NULL,
  `backoff_cap_seconds` int(10) unsigned NOT NULL,
  `resource_limits` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`resource_limits`)),
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`job_stage_policy_id`),
  UNIQUE KEY `uq_job_stage_policy` (`job_type_id`,`policy_version`,`stage_key`),
  UNIQUE KEY `uq_job_stage_order` (`job_type_id`,`policy_version`,`stage_order`),
  CONSTRAINT `fk_job_stage_policy_type` FOREIGN KEY (`job_type_id`) REFERENCES `job_types` (`job_type_id`),
  CONSTRAINT `ck_job_stage_progress` CHECK (`completed_progress_percent` >= 0 and `completed_progress_percent` <= 100),
  CONSTRAINT `ck_job_stage_attempts` CHECK (`max_attempts` between 1 and 20),
  CONSTRAINT `ck_job_stage_backoff` CHECK (`backoff_cap_seconds` >= `backoff_base_seconds`)
) ENGINE=InnoDB AUTO_INCREMENT=32 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_statuses` (
  `job_status_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `status_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  `is_terminal` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`job_status_id`),
  UNIQUE KEY `status_key` (`status_key`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_types` (
  `job_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `type_key` varchar(48) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`job_type_id`),
  UNIQUE KEY `type_key` (`type_key`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `media_assets` (
  `media_asset_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `asset_kind_id` smallint(5) unsigned NOT NULL,
  `uploaded_by_user_id` bigint(20) unsigned NOT NULL,
  `original_filename` varchar(255) NOT NULL,
  `storage_key` varchar(768) NOT NULL,
  `mime_type` varchar(127) NOT NULL,
  `byte_size` bigint(20) unsigned NOT NULL,
  `sha256` char(64) NOT NULL,
  `duration_ms` bigint(20) unsigned DEFAULT NULL,
  `width_px` int(10) unsigned DEFAULT NULL,
  `height_px` int(10) unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `deleted_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`media_asset_id`),
  UNIQUE KEY `storage_key` (`storage_key`),
  KEY `fk_asset_kind` (`asset_kind_id`),
  KEY `fk_asset_uploader` (`uploaded_by_user_id`),
  KEY `ix_asset_hash` (`workspace_id`,`sha256`),
  CONSTRAINT `fk_asset_kind` FOREIGN KEY (`asset_kind_id`) REFERENCES `asset_kinds` (`asset_kind_id`),
  CONSTRAINT `fk_asset_uploader` FOREIGN KEY (`uploaded_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_asset_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=364 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `media_streams` (
  `media_stream_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `stream_index` smallint(5) unsigned NOT NULL,
  `stream_type` enum('video','audio','subtitle') NOT NULL,
  `codec_name` varchar(64) DEFAULT NULL,
  `language_code` varchar(16) DEFAULT NULL,
  `sample_rate_hz` int(10) unsigned DEFAULT NULL,
  `channel_count` smallint(5) unsigned DEFAULT NULL,
  PRIMARY KEY (`media_stream_id`),
  UNIQUE KEY `uq_asset_stream` (`media_asset_id`,`stream_index`),
  CONSTRAINT `fk_stream_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=304 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `model_promotions` (
  `model_promotion_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `ai_model_version_id` bigint(20) unsigned NOT NULL,
  `training_run_id` bigint(20) unsigned NOT NULL,
  `promoted_by_user_id` bigint(20) unsigned NOT NULL,
  `from_status` enum('draft','evaluation','canary','production','retired','rejected') NOT NULL,
  `to_status` enum('evaluation','canary','production','retired','rejected') NOT NULL,
  `rollout_percent` decimal(5,2) NOT NULL DEFAULT 0.00,
  `rollback_model_version_id` bigint(20) unsigned DEFAULT NULL,
  `rationale` text NOT NULL,
  `promoted_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`model_promotion_id`),
  KEY `fk_promotion_model` (`ai_model_version_id`),
  KEY `fk_promotion_training` (`training_run_id`),
  KEY `fk_promotion_user` (`promoted_by_user_id`),
  KEY `fk_promotion_rollback` (`rollback_model_version_id`),
  CONSTRAINT `fk_promotion_model` FOREIGN KEY (`ai_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_promotion_rollback` FOREIGN KEY (`rollback_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_promotion_training` FOREIGN KEY (`training_run_id`) REFERENCES `training_runs` (`training_run_id`),
  CONSTRAINT `fk_promotion_user` FOREIGN KEY (`promoted_by_user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `monitoring_alert_rules` (
  `monitoring_alert_rule_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `rule_key` varchar(80) NOT NULL,
  `rule_version` varchar(48) NOT NULL DEFAULT 'alert-rule.v1',
  `operation_key` varchar(80) NOT NULL,
  `event_key` varchar(80) NOT NULL,
  `window_minutes` smallint(5) unsigned NOT NULL,
  `minimum_events` smallint(5) unsigned NOT NULL,
  `minimum_distinct_inputs` smallint(5) unsigned NOT NULL,
  `failure_rate_threshold` decimal(6,5) NOT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT 1,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`monitoring_alert_rule_id`),
  UNIQUE KEY `uq_monitoring_rule` (`workspace_id`,`rule_key`,`rule_version`),
  KEY `fk_monitoring_rule_user` (`created_by_user_id`),
  CONSTRAINT `fk_monitoring_rule_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_monitoring_rule_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_monitoring_rule_thresholds` CHECK (`window_minutes` between 1 and 1440 and `minimum_events` between 1 and 10000 and `minimum_distinct_inputs` between 1 and `minimum_events` and `failure_rate_threshold` > 0 and `failure_rate_threshold` <= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `monitoring_alerts` (
  `monitoring_alert_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `monitoring_alert_rule_id` bigint(20) unsigned NOT NULL,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `release_bundle_id` bigint(20) unsigned DEFAULT NULL,
  `classification` enum('isolated','systemic') NOT NULL,
  `status` enum('open','acknowledged','resolved') NOT NULL DEFAULT 'open',
  `event_count` int(10) unsigned NOT NULL,
  `failure_count` int(10) unsigned NOT NULL,
  `distinct_input_count` int(10) unsigned NOT NULL,
  `failure_rate` decimal(6,5) NOT NULL,
  `window_started_at` datetime(3) NOT NULL,
  `window_ended_at` datetime(3) NOT NULL,
  `evidence` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`evidence`)),
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`monitoring_alert_id`),
  KEY `fk_monitoring_alert_rule` (`monitoring_alert_rule_id`),
  KEY `fk_monitoring_alert_workspace` (`workspace_id`),
  KEY `fk_monitoring_alert_release` (`release_bundle_id`),
  CONSTRAINT `fk_monitoring_alert_release` FOREIGN KEY (`release_bundle_id`) REFERENCES `release_bundles` (`release_bundle_id`),
  CONSTRAINT `fk_monitoring_alert_rule` FOREIGN KEY (`monitoring_alert_rule_id`) REFERENCES `monitoring_alert_rules` (`monitoring_alert_rule_id`),
  CONSTRAINT `fk_monitoring_alert_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_monitoring_alert_evidence` CHECK (json_valid(`evidence`) and `failure_count` <= `event_count` and `failure_rate` >= 0 and `failure_rate` <= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `music_analyses` (
  `music_analysis_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `analysis_run_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `tempo_bpm` decimal(7,3) DEFAULT NULL,
  `time_signature_numerator` smallint(5) unsigned DEFAULT NULL,
  `confidence` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`music_analysis_id`),
  UNIQUE KEY `uq_music_analysis_asset` (`analysis_run_id`,`media_asset_id`),
  KEY `fk_music_analysis_asset` (`media_asset_id`),
  CONSTRAINT `fk_music_analysis_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_music_analysis_run` FOREIGN KEY (`analysis_run_id`) REFERENCES `analysis_runs` (`analysis_run_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `music_sections` (
  `music_section_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `music_analysis_id` bigint(20) unsigned NOT NULL,
  `sequence_no` smallint(5) unsigned NOT NULL,
  `section_kind` varchar(32) NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `energy` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`music_section_id`),
  UNIQUE KEY `uq_music_section_sequence` (`music_analysis_id`,`sequence_no`),
  CONSTRAINT `fk_music_section_analysis` FOREIGN KEY (`music_analysis_id`) REFERENCES `music_analyses` (`music_analysis_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_music_section_time` CHECK (`end_ms` > `start_ms`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `narrative_events` (
  `narrative_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `analysis_run_id` bigint(20) unsigned NOT NULL,
  `event_kind` varchar(48) NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `summary` varchar(500) NOT NULL,
  `importance` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`narrative_event_id`),
  KEY `fk_narrative_analysis` (`analysis_run_id`),
  CONSTRAINT `fk_narrative_analysis` FOREIGN KEY (`analysis_run_id`) REFERENCES `analysis_runs` (`analysis_run_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_narrative_time` CHECK (`end_ms` > `start_ms`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `niche_results` (
  `niche_result_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `analysis_run_id` bigint(20) unsigned NOT NULL,
  `niche_id` bigint(20) unsigned NOT NULL,
  `rank_no` smallint(5) unsigned NOT NULL,
  `confidence` decimal(6,5) NOT NULL,
  `reasoning` text DEFAULT NULL,
  PRIMARY KEY (`niche_result_id`),
  UNIQUE KEY `uq_niche_rank` (`analysis_run_id`,`rank_no`),
  UNIQUE KEY `uq_niche_result` (`analysis_run_id`,`niche_id`),
  KEY `fk_niche_result_niche` (`niche_id`),
  CONSTRAINT `fk_niche_result_analysis` FOREIGN KEY (`analysis_run_id`) REFERENCES `analysis_runs` (`analysis_run_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_niche_result_niche` FOREIGN KEY (`niche_id`) REFERENCES `niches` (`niche_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `niches` (
  `niche_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `parent_niche_id` bigint(20) unsigned DEFAULT NULL,
  `niche_key` varchar(120) NOT NULL,
  `display_name` varchar(160) NOT NULL,
  `description` text DEFAULT NULL,
  PRIMARY KEY (`niche_id`),
  UNIQUE KEY `niche_key` (`niche_key`),
  KEY `fk_niche_parent` (`parent_niche_id`),
  CONSTRAINT `fk_niche_parent` FOREIGN KEY (`parent_niche_id`) REFERENCES `niches` (`niche_id`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `notifications` (
  `notification_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `project_id` bigint(20) unsigned DEFAULT NULL,
  `notification_kind` varchar(48) NOT NULL,
  `title` varchar(180) NOT NULL,
  `body` varchar(1000) DEFAULT NULL,
  `read_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`notification_id`),
  KEY `fk_notification_project` (`project_id`),
  KEY `ix_notification_unread` (`user_id`,`read_at`,`created_at`),
  CONSTRAINT `fk_notification_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_notification_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `oauth_accounts` (
  `oauth_account_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `provider_key` varchar(40) NOT NULL,
  `provider_subject` varchar(191) NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`oauth_account_id`),
  UNIQUE KEY `uq_oauth_provider_subject` (`provider_key`,`provider_subject`),
  KEY `fk_oauth_user` (`user_id`),
  CONSTRAINT `fk_oauth_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `performance_snapshots` (
  `performance_snapshot_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `publication_target_id` bigint(20) unsigned NOT NULL,
  `captured_at` datetime(3) NOT NULL,
  `view_count` bigint(20) unsigned DEFAULT NULL,
  `like_count` bigint(20) unsigned DEFAULT NULL,
  `comment_count` bigint(20) unsigned DEFAULT NULL,
  `share_count` bigint(20) unsigned DEFAULT NULL,
  `save_count` bigint(20) unsigned DEFAULT NULL,
  `average_watch_ms` bigint(20) unsigned DEFAULT NULL,
  `completion_rate` decimal(7,6) DEFAULT NULL,
  `click_through_rate` decimal(7,6) DEFAULT NULL,
  PRIMARY KEY (`performance_snapshot_id`),
  UNIQUE KEY `uq_performance_capture` (`publication_target_id`,`captured_at`),
  CONSTRAINT `fk_performance_publication` FOREIGN KEY (`publication_target_id`) REFERENCES `publication_targets` (`publication_target_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `platform_accounts` (
  `platform_account_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `connected_by_user_id` bigint(20) unsigned NOT NULL,
  `platform_key` varchar(40) NOT NULL,
  `external_account_id` varchar(191) NOT NULL,
  `display_name` varchar(160) NOT NULL,
  `encrypted_credentials` blob DEFAULT NULL,
  `credential_expires_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `revoked_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`platform_account_id`),
  UNIQUE KEY `uq_platform_external_account` (`platform_key`,`external_account_id`),
  KEY `fk_platform_account_workspace` (`workspace_id`),
  KEY `fk_platform_account_user` (`connected_by_user_id`),
  CONSTRAINT `fk_platform_account_user` FOREIGN KEY (`connected_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_platform_account_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `policy_versions` (
  `policy_version_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `system_policy_id` bigint(20) unsigned NOT NULL,
  `version_label` varchar(80) NOT NULL,
  `schema_version` varchar(32) NOT NULL,
  `policy_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`policy_config`)),
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`policy_version_id`),
  UNIQUE KEY `uq_policy_version` (`system_policy_id`,`version_label`),
  CONSTRAINT `fk_policy_version_policy` FOREIGN KEY (`system_policy_id`) REFERENCES `system_policies` (`system_policy_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `preference_types` (
  `preference_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `preference_key` varchar(64) NOT NULL,
  `display_name` varchar(120) NOT NULL,
  `value_schema` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`value_schema`)),
  PRIMARY KEY (`preference_type_id`),
  UNIQUE KEY `preference_key` (`preference_key`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `processing_jobs` (
  `processing_job_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `guideline_version_id` bigint(20) unsigned DEFAULT NULL,
  `release_snapshot_id` bigint(20) unsigned DEFAULT NULL,
  `job_type_id` smallint(5) unsigned NOT NULL,
  `job_status_id` smallint(5) unsigned NOT NULL,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `request_id` varchar(64) DEFAULT NULL,
  `context_schema_version` varchar(32) NOT NULL DEFAULT 'context-envelope.v1',
  `priority` smallint(6) NOT NULL DEFAULT 0,
  `progress_percent` decimal(5,2) NOT NULL DEFAULT 0.00,
  `stage_key` varchar(48) NOT NULL DEFAULT 'queued',
  `attempts` smallint(5) unsigned NOT NULL DEFAULT 0,
  `lease_token` char(64) DEFAULT NULL,
  `lease_expires_at` datetime(3) DEFAULT NULL,
  `heartbeat_at` datetime(3) DEFAULT NULL,
  `max_attempts` tinyint(3) unsigned NOT NULL DEFAULT 3,
  `policy_version` varchar(48) NOT NULL DEFAULT 'job-policy.v1',
  `next_attempt_at` datetime(3) DEFAULT NULL,
  `checkpoint_schema_version` varchar(48) NOT NULL DEFAULT 'job-checkpoint.v1',
  `checkpoint_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`checkpoint_data`)),
  `timeout_seconds` int(10) unsigned NOT NULL DEFAULT 300,
  `worker_id` varchar(96) DEFAULT NULL,
  `cancel_requested_at` datetime(3) DEFAULT NULL,
  `cancel_requested_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `cancel_reason` varchar(500) DEFAULT NULL,
  `cancelled_at` datetime(3) DEFAULT NULL,
  `dead_lettered_at` datetime(3) DEFAULT NULL,
  `last_error_at` datetime(3) DEFAULT NULL,
  `lock_version` bigint(20) unsigned NOT NULL DEFAULT 0,
  `input_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`input_config`)),
  `error_code` varchar(80) DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `started_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`processing_job_id`),
  UNIQUE KEY `uq_job_requester_request` (`requested_by_user_id`,`request_id`),
  KEY `fk_job_project` (`project_id`),
  KEY `fk_job_type` (`job_type_id`),
  KEY `ix_job_queue` (`job_status_id`,`priority`,`queued_at`),
  KEY `ix_job_video_status` (`video_id`,`job_status_id`,`queued_at`),
  KEY `fk_job_video_project` (`video_id`,`project_id`),
  KEY `fk_job_guideline_project` (`guideline_version_id`,`project_id`),
  KEY `ix_job_guideline_status` (`guideline_version_id`,`job_status_id`,`queued_at`),
  KEY `ix_job_document_lease` (`job_status_id`,`lease_expires_at`,`attempts`),
  KEY `fk_job_cancel_requester` (`cancel_requested_by_user_id`),
  KEY `ix_job_due_queue` (`job_status_id`,`next_attempt_at`,`priority`,`queued_at`),
  KEY `fk_job_release_snapshot` (`release_snapshot_id`),
  CONSTRAINT `fk_job_cancel_requester` FOREIGN KEY (`cancel_requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_job_guideline_project` FOREIGN KEY (`guideline_version_id`, `project_id`) REFERENCES `guideline_versions` (`guideline_version_id`, `project_id`),
  CONSTRAINT `fk_job_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_release_snapshot` FOREIGN KEY (`release_snapshot_id`) REFERENCES `release_snapshots` (`release_snapshot_id`),
  CONSTRAINT `fk_job_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_job_status` FOREIGN KEY (`job_status_id`) REFERENCES `job_statuses` (`job_status_id`),
  CONSTRAINT `fk_job_type` FOREIGN KEY (`job_type_id`) REFERENCES `job_types` (`job_type_id`),
  CONSTRAINT `fk_job_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`),
  CONSTRAINT `ck_job_progress` CHECK (`progress_percent` >= 0 and `progress_percent` <= 100),
  CONSTRAINT `ck_job_attempt_limit` CHECK (`max_attempts` between 1 and 20),
  CONSTRAINT `ck_job_timeout` CHECK (`timeout_seconds` between 1 and 86400)
) ENGINE=InnoDB AUTO_INCREMENT=315 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_assets` (
  `project_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `asset_role_id` smallint(5) unsigned NOT NULL,
  `sort_order` smallint(5) unsigned NOT NULL DEFAULT 0,
  PRIMARY KEY (`project_id`,`media_asset_id`,`asset_role_id`),
  KEY `fk_project_asset_media` (`media_asset_id`),
  KEY `fk_project_asset_role` (`asset_role_id`),
  CONSTRAINT `fk_project_asset_media` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_project_asset_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_project_asset_role` FOREIGN KEY (`asset_role_id`) REFERENCES `asset_roles` (`asset_role_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_comments` (
  `project_comment_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `parent_comment_id` bigint(20) unsigned DEFAULT NULL,
  `body` text NOT NULL,
  `timeline_ms` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `resolved_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`project_comment_id`),
  KEY `fk_comment_project` (`project_id`),
  KEY `fk_comment_user` (`user_id`),
  KEY `fk_comment_parent` (`parent_comment_id`),
  CONSTRAINT `fk_comment_parent` FOREIGN KEY (`parent_comment_id`) REFERENCES `project_comments` (`project_comment_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_comment_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_comment_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_defaults` (
  `project_id` bigint(20) unsigned NOT NULL,
  `revision` bigint(20) unsigned NOT NULL DEFAULT 1,
  `target_platform` varchar(40) NOT NULL DEFAULT 'All platforms',
  `objective` varchar(120) NOT NULL DEFAULT 'Grow reach',
  `min_duration_ms` int(10) unsigned NOT NULL DEFAULT 15000,
  `max_duration_ms` int(10) unsigned NOT NULL DEFAULT 45000,
  `edit_intensity` enum('calm','balanced','energetic') NOT NULL DEFAULT 'balanced',
  `updated_by_user_id` bigint(20) unsigned NOT NULL,
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`project_id`),
  KEY `fk_project_defaults_user` (`updated_by_user_id`),
  CONSTRAINT `fk_project_defaults_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_project_defaults_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `ck_project_defaults_duration` CHECK (`max_duration_ms` >= `min_duration_ms` and `min_duration_ms` between 1000 and 90000 and `max_duration_ms` between 1000 and 90000)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_statuses` (
  `project_status_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `status_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`project_status_id`),
  UNIQUE KEY `status_key` (`status_key`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_tags` (
  `project_id` bigint(20) unsigned NOT NULL,
  `tag_id` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`project_id`,`tag_id`),
  KEY `fk_project_tag_tag` (`tag_id`),
  CONSTRAINT `fk_project_tag_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_project_tag_tag` FOREIGN KEY (`tag_id`) REFERENCES `tags` (`tag_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_video_setting_overrides` (
  `video_id` bigint(20) unsigned NOT NULL,
  `setting_key` enum('target_platform','objective','min_duration_ms','max_duration_ms','edit_intensity') NOT NULL,
  `value_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`value_json`)),
  `updated_by_user_id` bigint(20) unsigned NOT NULL,
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`video_id`,`setting_key`),
  KEY `fk_video_setting_user` (`updated_by_user_id`),
  CONSTRAINT `fk_video_setting_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_video_setting_video` FOREIGN KEY (`video_id`) REFERENCES `project_videos` (`video_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `project_videos` (
  `video_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `name` varchar(160) NOT NULL,
  `sort_order` smallint(5) unsigned NOT NULL DEFAULT 0,
  `clip_count_mode` enum('fixed','ai') NOT NULL DEFAULT 'fixed',
  `requested_clip_count` tinyint(3) unsigned NOT NULL DEFAULT 3,
  `status` enum('uploaded','analyzing','ready','failed','archived') NOT NULL DEFAULT 'uploaded',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  `archived_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`video_id`),
  UNIQUE KEY `uq_project_video_asset` (`project_id`,`media_asset_id`),
  UNIQUE KEY `uq_video_project` (`video_id`,`project_id`),
  KEY `ix_project_video_order` (`project_id`,`archived_at`,`sort_order`,`video_id`),
  KEY `fk_project_video_media` (`media_asset_id`),
  CONSTRAINT `fk_project_video_media` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_project_video_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_project_video_clip_count` CHECK (`requested_clip_count` between 1 and 5)
) ENGINE=InnoDB AUTO_INCREMENT=151 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `projects` (
  `project_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `folder_id` bigint(20) unsigned DEFAULT NULL,
  `project_status_id` smallint(5) unsigned NOT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `create_request_id` varchar(64) DEFAULT NULL,
  `name` varchar(160) NOT NULL,
  `objective` varchar(255) DEFAULT NULL,
  `target_platform` varchar(40) DEFAULT NULL,
  `videos_revision` bigint(20) unsigned NOT NULL DEFAULT 0,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  `archived_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`project_id`),
  UNIQUE KEY `uq_project_create_request` (`created_by_user_id`,`create_request_id`),
  KEY `fk_project_folder` (`folder_id`),
  KEY `fk_project_status` (`project_status_id`),
  KEY `ix_project_workspace_updated` (`workspace_id`,`updated_at`),
  CONSTRAINT `fk_project_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_project_folder` FOREIGN KEY (`folder_id`) REFERENCES `folders` (`folder_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_project_status` FOREIGN KEY (`project_status_id`) REFERENCES `project_statuses` (`project_status_id`),
  CONSTRAINT `fk_project_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=126 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `publication_jobs` (
  `publication_job_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `render_output_id` bigint(20) unsigned NOT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `caption_text` text DEFAULT NULL,
  `scheduled_at` datetime(3) DEFAULT NULL,
  `status` enum('draft','scheduled','publishing','published','partially_failed','failed','cancelled') NOT NULL DEFAULT 'draft',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`publication_job_id`),
  KEY `fk_publication_output` (`render_output_id`),
  KEY `fk_publication_creator` (`created_by_user_id`),
  CONSTRAINT `fk_publication_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_publication_output` FOREIGN KEY (`render_output_id`) REFERENCES `render_outputs` (`render_output_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `publication_targets` (
  `publication_target_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `publication_job_id` bigint(20) unsigned NOT NULL,
  `platform_account_id` bigint(20) unsigned NOT NULL,
  `external_post_id` varchar(191) DEFAULT NULL,
  `status` enum('pending','publishing','published','failed','cancelled') NOT NULL DEFAULT 'pending',
  `published_at` datetime(3) DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  PRIMARY KEY (`publication_target_id`),
  UNIQUE KEY `uq_publication_platform` (`publication_job_id`,`platform_account_id`),
  KEY `fk_publication_target_account` (`platform_account_id`),
  CONSTRAINT `fk_publication_target_account` FOREIGN KEY (`platform_account_id`) REFERENCES `platform_accounts` (`platform_account_id`),
  CONSTRAINT `fk_publication_target_job` FOREIGN KEY (`publication_job_id`) REFERENCES `publication_jobs` (`publication_job_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `reframe_keyframes` (
  `reframe_keyframe_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `reframe_track_id` bigint(20) unsigned NOT NULL,
  `at_ms` bigint(20) unsigned NOT NULL,
  `center_x` decimal(7,6) NOT NULL,
  `center_y` decimal(7,6) NOT NULL,
  `zoom` decimal(7,4) NOT NULL DEFAULT 1.0000,
  PRIMARY KEY (`reframe_keyframe_id`),
  UNIQUE KEY `uq_reframe_time` (`reframe_track_id`,`at_ms`),
  CONSTRAINT `fk_reframe_keyframe_track` FOREIGN KEY (`reframe_track_id`) REFERENCES `reframe_tracks` (`reframe_track_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `reframe_tracks` (
  `reframe_track_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `aspect_ratio` varchar(16) NOT NULL,
  `tracking_mode` enum('speaker','face','object','manual','auto') NOT NULL DEFAULT 'auto',
  PRIMARY KEY (`reframe_track_id`),
  UNIQUE KEY `uq_reframe_version_ratio` (`edit_version_id`,`aspect_ratio`),
  CONSTRAINT `fk_reframe_track_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=112 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `release_audit_events` (
  `release_audit_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `actor_user_id` bigint(20) unsigned NOT NULL,
  `action_key` enum('bootstrap','promote','pause','rollback','recover') NOT NULL,
  `request_id` varchar(64) NOT NULL,
  `before_release_bundle_id` bigint(20) unsigned DEFAULT NULL,
  `after_release_bundle_id` bigint(20) unsigned DEFAULT NULL,
  `before_state` enum('active','paused') DEFAULT NULL,
  `after_state` enum('active','paused') NOT NULL,
  `pointer_lock_version` bigint(20) unsigned NOT NULL,
  `reason` varchar(500) NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`release_audit_event_id`),
  UNIQUE KEY `uq_release_audit_request` (`workspace_id`,`actor_user_id`,`action_key`,`request_id`),
  KEY `fk_release_audit_actor` (`actor_user_id`),
  KEY `fk_release_audit_before` (`before_release_bundle_id`),
  KEY `fk_release_audit_after` (`after_release_bundle_id`),
  CONSTRAINT `fk_release_audit_actor` FOREIGN KEY (`actor_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_release_audit_after` FOREIGN KEY (`after_release_bundle_id`) REFERENCES `release_bundles` (`release_bundle_id`),
  CONSTRAINT `fk_release_audit_before` FOREIGN KEY (`before_release_bundle_id`) REFERENCES `release_bundles` (`release_bundle_id`),
  CONSTRAINT `fk_release_audit_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_release_audit_events_immutable BEFORE UPDATE ON release_audit_events
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_audit_events are immutable' */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `release_bundle_components` (
  `release_bundle_id` bigint(20) unsigned NOT NULL,
  `slot_key` varchar(48) NOT NULL,
  `sequence_no` smallint(5) unsigned NOT NULL DEFAULT 1,
  `release_component_version_id` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`release_bundle_id`,`slot_key`,`sequence_no`),
  UNIQUE KEY `uq_release_bundle_component` (`release_bundle_id`,`release_component_version_id`),
  KEY `fk_release_bundle_component_version` (`release_component_version_id`),
  CONSTRAINT `fk_release_bundle_component_bundle` FOREIGN KEY (`release_bundle_id`) REFERENCES `release_bundles` (`release_bundle_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_release_bundle_component_version` FOREIGN KEY (`release_component_version_id`) REFERENCES `release_component_versions` (`release_component_version_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `release_bundles` (
  `release_bundle_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `version_label` varchar(160) NOT NULL,
  `manifest_schema_version` varchar(48) NOT NULL DEFAULT 'release-manifest.v1',
  `manifest` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`manifest`)),
  `manifest_checksum` char(64) NOT NULL,
  `status` enum('registered','approved','retired') NOT NULL DEFAULT 'registered',
  `rollback_release_bundle_id` bigint(20) unsigned DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`release_bundle_id`),
  UNIQUE KEY `uq_release_bundle_label` (`workspace_id`,`version_label`),
  UNIQUE KEY `uq_release_bundle_identity` (`release_bundle_id`,`workspace_id`),
  KEY `fk_release_bundle_rollback` (`rollback_release_bundle_id`),
  KEY `fk_release_bundle_creator` (`created_by_user_id`),
  CONSTRAINT `fk_release_bundle_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_release_bundle_rollback` FOREIGN KEY (`rollback_release_bundle_id`) REFERENCES `release_bundles` (`release_bundle_id`),
  CONSTRAINT `fk_release_bundle_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_release_bundle_manifest` CHECK (json_valid(`manifest`) and `manifest_checksum` regexp '^[0-9a-f]{64}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_release_bundles_immutable BEFORE UPDATE ON release_bundles
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_bundles are immutable' */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `release_component_versions` (
  `release_component_version_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `release_component_id` bigint(20) unsigned NOT NULL,
  `version_label` varchar(160) NOT NULL,
  `availability` enum('recorded','unavailable','not_applicable') NOT NULL,
  `checksum_sha256` char(64) DEFAULT NULL,
  `unavailable_reason` varchar(500) DEFAULT NULL,
  `version_metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`version_metadata`)),
  `status` enum('registered','approved','retired') NOT NULL DEFAULT 'registered',
  `rollback_component_version_id` bigint(20) unsigned DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`release_component_version_id`),
  UNIQUE KEY `uq_release_component_version` (`release_component_id`,`version_label`),
  UNIQUE KEY `uq_release_component_version_identity` (`release_component_version_id`,`release_component_id`),
  KEY `fk_release_version_rollback` (`rollback_component_version_id`),
  KEY `fk_release_version_creator` (`created_by_user_id`),
  CONSTRAINT `fk_release_version_component` FOREIGN KEY (`release_component_id`) REFERENCES `release_components` (`release_component_id`),
  CONSTRAINT `fk_release_version_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_release_version_rollback` FOREIGN KEY (`rollback_component_version_id`) REFERENCES `release_component_versions` (`release_component_version_id`),
  CONSTRAINT `ck_release_version_checksum` CHECK (`checksum_sha256` is null or `checksum_sha256` regexp '^[0-9a-f]{64}$'),
  CONSTRAINT `ck_release_version_availability` CHECK (`availability` = 'recorded' and `unavailable_reason` is null or `availability` <> 'recorded' and `unavailable_reason` is not null),
  CONSTRAINT `ck_release_version_metadata` CHECK (json_valid(`version_metadata`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_release_component_versions_immutable BEFORE UPDATE ON release_component_versions
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_component_versions are immutable' */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `release_components` (
  `release_component_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `component_key` varchar(96) NOT NULL,
  `component_type` enum('model','prompt','schema','policy','guideline','creative_library','renderer','dependency','hardware','dataset','configuration') NOT NULL,
  `display_name` varchar(160) NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`release_component_id`),
  UNIQUE KEY `component_key` (`component_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `release_snapshots` (
  `release_snapshot_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `release_bundle_id` bigint(20) unsigned NOT NULL,
  `pointer_lock_version` bigint(20) unsigned NOT NULL,
  `manifest_schema_version` varchar(48) NOT NULL,
  `exact_manifest` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`exact_manifest`)),
  `manifest_checksum` char(64) NOT NULL,
  `context_schema_version` varchar(48) NOT NULL DEFAULT 'context-envelope.v1',
  `project_id` bigint(20) unsigned DEFAULT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `guideline_version_id` bigint(20) unsigned DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `operation_key` varchar(80) NOT NULL,
  `request_id` varchar(64) NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`release_snapshot_id`),
  UNIQUE KEY `uq_release_snapshot_request` (`workspace_id`,`created_by_user_id`,`operation_key`,`request_id`),
  UNIQUE KEY `uq_release_snapshot_context` (`release_snapshot_id`,`workspace_id`),
  KEY `fk_release_snapshot_bundle` (`release_bundle_id`,`workspace_id`),
  KEY `fk_release_snapshot_project` (`project_id`),
  KEY `fk_release_snapshot_video_project` (`video_id`,`project_id`),
  KEY `fk_release_snapshot_guideline_project` (`guideline_version_id`,`project_id`),
  KEY `fk_release_snapshot_user` (`created_by_user_id`),
  CONSTRAINT `fk_release_snapshot_bundle` FOREIGN KEY (`release_bundle_id`, `workspace_id`) REFERENCES `release_bundles` (`release_bundle_id`, `workspace_id`),
  CONSTRAINT `fk_release_snapshot_guideline_project` FOREIGN KEY (`guideline_version_id`, `project_id`) REFERENCES `guideline_versions` (`guideline_version_id`, `project_id`),
  CONSTRAINT `fk_release_snapshot_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_release_snapshot_user` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_release_snapshot_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`),
  CONSTRAINT `fk_release_snapshot_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_release_snapshot_manifest` CHECK (json_valid(`exact_manifest`) and `manifest_checksum` regexp '^[0-9a-f]{64}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_release_snapshots_immutable BEFORE UPDATE ON release_snapshots
FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='release_snapshots are immutable' */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `render_jobs` (
  `render_job_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned NOT NULL,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `render_preset_id` bigint(20) unsigned NOT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
  `release_snapshot_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`render_job_id`),
  KEY `fk_render_job_edit_version` (`edit_version_id`),
  KEY `fk_render_job_preset` (`render_preset_id`),
  KEY `fk_render_job_processing` (`processing_job_id`),
  KEY `ix_render_video_status` (`video_id`,`status`,`created_at`),
  KEY `fk_render_project` (`project_id`),
  KEY `fk_render_video_project` (`video_id`,`project_id`),
  KEY `fk_render_release_snapshot` (`release_snapshot_id`),
  CONSTRAINT `fk_render_job_edit_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`),
  CONSTRAINT `fk_render_job_preset` FOREIGN KEY (`render_preset_id`) REFERENCES `render_presets` (`render_preset_id`),
  CONSTRAINT `fk_render_job_processing` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_render_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_render_release_snapshot` FOREIGN KEY (`release_snapshot_id`) REFERENCES `release_snapshots` (`release_snapshot_id`),
  CONSTRAINT `fk_render_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=105 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `render_outputs` (
  `render_output_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `render_job_id` bigint(20) unsigned NOT NULL,
  `media_asset_id` bigint(20) unsigned NOT NULL,
  `output_kind` enum('video','thumbnail','caption_file','preview') NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`render_output_id`),
  UNIQUE KEY `uq_render_output_kind` (`render_job_id`,`output_kind`),
  KEY `fk_render_output_asset` (`media_asset_id`),
  CONSTRAINT `fk_render_output_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`),
  CONSTRAINT `fk_render_output_job` FOREIGN KEY (`render_job_id`) REFERENCES `render_jobs` (`render_job_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=98 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `render_presets` (
  `render_preset_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned DEFAULT NULL,
  `name` varchar(120) NOT NULL,
  `width_px` int(10) unsigned NOT NULL,
  `height_px` int(10) unsigned NOT NULL,
  `frame_rate` decimal(6,3) NOT NULL,
  `video_codec` varchar(64) NOT NULL,
  `audio_codec` varchar(64) NOT NULL,
  `bitrate_kbps` int(10) unsigned DEFAULT NULL,
  `renderer_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`renderer_config`)),
  PRIMARY KEY (`render_preset_id`),
  UNIQUE KEY `uq_render_preset_workspace_name` (`workspace_id`,`name`),
  CONSTRAINT `fk_render_preset_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `roles` (
  `role_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `role_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`role_id`),
  UNIQUE KEY `role_key` (`role_key`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `schema_migrations` (
  `migration_name` varchar(191) NOT NULL,
  `applied_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`migration_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `score_types` (
  `score_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `score_key` varchar(48) NOT NULL,
  `display_name` varchar(100) NOT NULL,
  `description` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`score_type_id`),
  UNIQUE KEY `score_key` (`score_key`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `shot_events` (
  `shot_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `analysis_run_id` bigint(20) unsigned NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `transition_kind` varchar(32) DEFAULT NULL,
  `confidence` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`shot_event_id`),
  KEY `fk_shot_analysis` (`analysis_run_id`),
  CONSTRAINT `fk_shot_analysis` FOREIGN KEY (`analysis_run_id`) REFERENCES `analysis_runs` (`analysis_run_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_shot_time` CHECK (`end_ms` > `start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=92 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `system_policies` (
  `system_policy_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `policy_key` varchar(80) NOT NULL,
  `display_name` varchar(120) NOT NULL,
  `policy_scope` enum('generation','ranking','hooks','captions','beat_sync','safety','render') NOT NULL,
  PRIMARY KEY (`system_policy_id`),
  UNIQUE KEY `policy_key` (`policy_key`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `tags` (
  `tag_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `name` varchar(64) NOT NULL,
  `color_hex` char(7) DEFAULT NULL,
  PRIMARY KEY (`tag_id`),
  UNIQUE KEY `uq_workspace_tag` (`workspace_id`,`name`),
  CONSTRAINT `fk_tag_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `telemetry_events` (
  `telemetry_event_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `event_schema_version` varchar(48) NOT NULL DEFAULT 'telemetry-event.v1',
  `workspace_id` bigint(20) unsigned NOT NULL,
  `release_snapshot_id` bigint(20) unsigned DEFAULT NULL,
  `project_id` bigint(20) unsigned DEFAULT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
  `generation_run_id` bigint(20) unsigned DEFAULT NULL,
  `edit_version_id` bigint(20) unsigned DEFAULT NULL,
  `render_job_id` bigint(20) unsigned DEFAULT NULL,
  `operation_key` varchar(80) NOT NULL,
  `event_key` varchar(80) NOT NULL,
  `outcome` enum('success','failure','cancelled','info') NOT NULL,
  `input_key_hash` char(64) NOT NULL,
  `error_code` varchar(80) DEFAULT NULL,
  `duration_ms` bigint(20) unsigned DEFAULT NULL,
  `safe_dimensions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`safe_dimensions`)),
  `retention_expires_at` datetime(3) NOT NULL,
  `occurred_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`telemetry_event_id`),
  KEY `ix_telemetry_alert_window` (`workspace_id`,`operation_key`,`event_key`,`occurred_at`,`outcome`),
  KEY `ix_telemetry_retention` (`retention_expires_at`),
  KEY `fk_telemetry_snapshot` (`release_snapshot_id`,`workspace_id`),
  KEY `fk_telemetry_project` (`project_id`),
  KEY `fk_telemetry_video_project` (`video_id`,`project_id`),
  KEY `fk_telemetry_job` (`processing_job_id`),
  KEY `fk_telemetry_generation` (`generation_run_id`),
  KEY `fk_telemetry_edit` (`edit_version_id`),
  KEY `fk_telemetry_render` (`render_job_id`),
  CONSTRAINT `fk_telemetry_edit` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_telemetry_generation` FOREIGN KEY (`generation_run_id`) REFERENCES `generation_runs` (`generation_run_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_telemetry_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_telemetry_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_telemetry_render` FOREIGN KEY (`render_job_id`) REFERENCES `render_jobs` (`render_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_telemetry_snapshot` FOREIGN KEY (`release_snapshot_id`, `workspace_id`) REFERENCES `release_snapshots` (`release_snapshot_id`, `workspace_id`),
  CONSTRAINT `fk_telemetry_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`),
  CONSTRAINT `fk_telemetry_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_telemetry_dimensions` CHECK (json_valid(`safe_dimensions`) and `input_key_hash` regexp '^[0-9a-f]{64}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `training_consents` (
  `training_consent_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `consent_scope` enum('feedback_only','feedback_and_derived_text','media_samples') NOT NULL,
  `decision` enum('granted','denied','withdrawn') NOT NULL,
  `policy_version` varchar(32) NOT NULL,
  `decided_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `supersedes_consent_id` bigint(20) unsigned DEFAULT NULL,
  PRIMARY KEY (`training_consent_id`),
  KEY `fk_training_consent_workspace` (`workspace_id`),
  KEY `fk_training_consent_supersedes` (`supersedes_consent_id`),
  KEY `ix_training_consent_current` (`user_id`,`workspace_id`,`decided_at`),
  CONSTRAINT `fk_training_consent_supersedes` FOREIGN KEY (`supersedes_consent_id`) REFERENCES `training_consents` (`training_consent_id`),
  CONSTRAINT `fk_training_consent_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_training_consent_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `training_examples` (
  `training_example_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `feedback_event_id` bigint(20) unsigned NOT NULL,
  `data_provenance_id` bigint(20) unsigned NOT NULL,
  `task_type` enum('ranking','hook_selection','boundary','caption','reframe','beat_sync','niche') NOT NULL,
  `input_schema_version` varchar(32) NOT NULL,
  `input_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`input_payload`)),
  `output_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`output_payload`)),
  `quality_status` enum('pending','accepted','rejected','quarantined','deleted') NOT NULL DEFAULT 'pending',
  `validated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `validated_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`training_example_id`),
  UNIQUE KEY `feedback_event_id` (`feedback_event_id`),
  KEY `fk_training_example_provenance` (`data_provenance_id`),
  KEY `fk_training_example_validator` (`validated_by_user_id`),
  CONSTRAINT `fk_training_example_feedback` FOREIGN KEY (`feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_training_example_provenance` FOREIGN KEY (`data_provenance_id`) REFERENCES `data_provenance` (`data_provenance_id`),
  CONSTRAINT `fk_training_example_validator` FOREIGN KEY (`validated_by_user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `training_labels` (
  `training_label_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `training_example_id` bigint(20) unsigned NOT NULL,
  `label_key` varchar(80) NOT NULL,
  `label_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`label_value`)),
  `label_source` enum('implicit_user_action','explicit_user_rating','human_review','platform_metric','rule') NOT NULL,
  `confidence` decimal(6,5) NOT NULL,
  PRIMARY KEY (`training_label_id`),
  UNIQUE KEY `uq_training_label` (`training_example_id`,`label_key`,`label_source`),
  CONSTRAINT `fk_training_label_example` FOREIGN KEY (`training_example_id`) REFERENCES `training_examples` (`training_example_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `training_runs` (
  `training_run_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `dataset_id` bigint(20) unsigned NOT NULL,
  `base_model_version_id` bigint(20) unsigned NOT NULL,
  `output_model_version_id` bigint(20) unsigned DEFAULT NULL,
  `training_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`training_config`)),
  `random_seed` bigint(20) unsigned NOT NULL,
  `code_commit_sha` char(40) DEFAULT NULL,
  `status` enum('queued','running','succeeded','failed','cancelled') NOT NULL DEFAULT 'queued',
  `started_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`training_run_id`),
  KEY `fk_training_run_dataset` (`dataset_id`),
  KEY `fk_training_run_base_model` (`base_model_version_id`),
  KEY `fk_training_run_output_model` (`output_model_version_id`),
  CONSTRAINT `fk_training_run_base_model` FOREIGN KEY (`base_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_training_run_dataset` FOREIGN KEY (`dataset_id`) REFERENCES `datasets` (`dataset_id`),
  CONSTRAINT `fk_training_run_output_model` FOREIGN KEY (`output_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `transcript_segments` (
  `transcript_segment_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `transcript_id` bigint(20) unsigned NOT NULL,
  `sequence_no` int(10) unsigned NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `speaker_label` varchar(80) DEFAULT NULL,
  `segment_text` text NOT NULL,
  `confidence` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`transcript_segment_id`),
  UNIQUE KEY `uq_transcript_sequence` (`transcript_id`,`sequence_no`),
  CONSTRAINT `fk_segment_transcript` FOREIGN KEY (`transcript_id`) REFERENCES `transcripts` (`transcript_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_segment_time` CHECK (`end_ms` > `start_ms`)
) ENGINE=InnoDB AUTO_INCREMENT=391 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `transcript_words` (
  `transcript_word_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `transcript_segment_id` bigint(20) unsigned NOT NULL,
  `sequence_no` int(10) unsigned NOT NULL,
  `start_ms` bigint(20) unsigned NOT NULL,
  `end_ms` bigint(20) unsigned NOT NULL,
  `word_text` varchar(255) NOT NULL,
  `probability` decimal(6,5) DEFAULT NULL,
  PRIMARY KEY (`transcript_word_id`),
  UNIQUE KEY `uq_transcript_word_sequence` (`transcript_segment_id`,`sequence_no`),
  CONSTRAINT `fk_transcript_word_segment` FOREIGN KEY (`transcript_segment_id`) REFERENCES `transcript_segments` (`transcript_segment_id`) ON DELETE CASCADE,
  CONSTRAINT `ck_transcript_word_time` CHECK (`end_ms` > `start_ms`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `transcripts` (
  `transcript_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `analysis_run_id` bigint(20) unsigned NOT NULL,
  `language_code` varchar(16) NOT NULL,
  `full_text` longtext NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`transcript_id`),
  UNIQUE KEY `analysis_run_id` (`analysis_run_id`),
  CONSTRAINT `fk_transcript_analysis` FOREIGN KEY (`analysis_run_id`) REFERENCES `analysis_runs` (`analysis_run_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=59 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `upload_requests` (
  `upload_request_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `workspace_id` bigint(20) unsigned NOT NULL,
  `request_id` varchar(64) NOT NULL,
  `requested_project_id` bigint(20) unsigned DEFAULT NULL,
  `project_id` bigint(20) unsigned DEFAULT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `media_asset_id` bigint(20) unsigned DEFAULT NULL,
  `status` enum('processing','completed','failed') NOT NULL DEFAULT 'processing',
  `error_code` varchar(80) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`upload_request_id`),
  UNIQUE KEY `uq_upload_request` (`requested_by_user_id`,`request_id`),
  KEY `fk_upload_request_workspace` (`workspace_id`),
  KEY `fk_upload_requested_project` (`requested_project_id`),
  KEY `fk_upload_project` (`project_id`),
  KEY `fk_upload_video` (`video_id`),
  KEY `fk_upload_asset` (`media_asset_id`),
  CONSTRAINT `fk_upload_asset` FOREIGN KEY (`media_asset_id`) REFERENCES `media_assets` (`media_asset_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_upload_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_upload_request_user` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_upload_request_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_upload_requested_project` FOREIGN KEY (`requested_project_id`) REFERENCES `projects` (`project_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_upload_video` FOREIGN KEY (`video_id`) REFERENCES `project_videos` (`video_id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=123 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_preferences` (
  `user_preference_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `preference_type_id` smallint(5) unsigned NOT NULL,
  `niche_id` bigint(20) unsigned DEFAULT NULL,
  `source_feedback_event_id` bigint(20) unsigned DEFAULT NULL,
  `preference_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`preference_value`)),
  `confidence` decimal(6,5) NOT NULL,
  `effective_from` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `effective_to` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`user_preference_id`),
  KEY `fk_user_preference_type` (`preference_type_id`),
  KEY `fk_user_preference_niche` (`niche_id`),
  KEY `fk_user_preference_feedback` (`source_feedback_event_id`),
  KEY `ix_current_preference` (`user_id`,`preference_type_id`,`niche_id`,`effective_to`),
  CONSTRAINT `fk_user_preference_feedback` FOREIGN KEY (`source_feedback_event_id`) REFERENCES `feedback_events` (`feedback_event_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_user_preference_niche` FOREIGN KEY (`niche_id`) REFERENCES `niches` (`niche_id`),
  CONSTRAINT `fk_user_preference_type` FOREIGN KEY (`preference_type_id`) REFERENCES `preference_types` (`preference_type_id`),
  CONSTRAINT `fk_user_preference_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_sessions` (
  `session_id` char(64) NOT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `last_seen_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`session_id`),
  KEY `fk_session_user` (`user_id`),
  KEY `ix_session_expiry` (`expires_at`),
  CONSTRAINT `fk_session_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_settings` (
  `user_id` bigint(20) unsigned NOT NULL,
  `theme` enum('system','dark','light') NOT NULL DEFAULT 'dark',
  `reduced_motion` tinyint(1) NOT NULL DEFAULT 0,
  `high_contrast` tinyint(1) NOT NULL DEFAULT 0,
  `captions_default_on` tinyint(1) NOT NULL DEFAULT 1,
  `notification_email` tinyint(1) NOT NULL DEFAULT 1,
  `notification_push` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`user_id`),
  CONSTRAINT `fk_user_settings_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `users` (
  `user_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `email` varchar(254) NOT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `display_name` varchar(120) NOT NULL,
  `avatar_url` varchar(1024) DEFAULT NULL,
  `locale` varchar(16) NOT NULL DEFAULT 'en',
  `timezone` varchar(64) NOT NULL DEFAULT 'UTC',
  `email_verified_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  `deleted_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=150 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workspace_members` (
  `workspace_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `role_id` smallint(5) unsigned NOT NULL,
  `joined_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`workspace_id`,`user_id`),
  KEY `fk_member_user` (`user_id`),
  KEY `fk_member_role` (`role_id`),
  CONSTRAINT `fk_member_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`role_id`),
  CONSTRAINT `fk_member_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_member_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workspace_release_pointers` (
  `workspace_id` bigint(20) unsigned NOT NULL,
  `current_release_bundle_id` bigint(20) unsigned NOT NULL,
  `previous_release_bundle_id` bigint(20) unsigned DEFAULT NULL,
  `state` enum('active','paused') NOT NULL DEFAULT 'active',
  `lock_version` bigint(20) unsigned NOT NULL DEFAULT 1,
  `updated_by_user_id` bigint(20) unsigned DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL DEFAULT current_timestamp(3) ON UPDATE current_timestamp(3),
  PRIMARY KEY (`workspace_id`),
  KEY `fk_release_pointer_current` (`current_release_bundle_id`,`workspace_id`),
  KEY `fk_release_pointer_previous` (`previous_release_bundle_id`,`workspace_id`),
  KEY `fk_release_pointer_user` (`updated_by_user_id`),
  CONSTRAINT `fk_release_pointer_current` FOREIGN KEY (`current_release_bundle_id`, `workspace_id`) REFERENCES `release_bundles` (`release_bundle_id`, `workspace_id`),
  CONSTRAINT `fk_release_pointer_previous` FOREIGN KEY (`previous_release_bundle_id`, `workspace_id`) REFERENCES `release_bundles` (`release_bundle_id`, `workspace_id`),
  CONSTRAINT `fk_release_pointer_user` FOREIGN KEY (`updated_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_release_pointer_workspace` FOREIGN KEY (`workspace_id`) REFERENCES `workspaces` (`workspace_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `workspaces` (
  `workspace_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(120) NOT NULL,
  `slug` varchar(120) NOT NULL,
  `owner_user_id` bigint(20) unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`workspace_id`),
  UNIQUE KEY `slug` (`slug`),
  KEY `fk_workspace_owner` (`owner_user_id`),
  CONSTRAINT `fk_workspace_owner` FOREIGN KEY (`owner_user_id`) REFERENCES `users` (`user_id`)
) ENGINE=InnoDB AUTO_INCREMENT=141 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

