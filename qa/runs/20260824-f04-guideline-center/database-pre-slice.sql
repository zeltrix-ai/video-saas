-- MariaDB dump 10.19  Distrib 10.4.32-MariaDB, for Win64 (AMD64)
--
-- Host: localhost    Database: clip_saas
-- ------------------------------------------------------
-- Server version	10.4.32-MariaDB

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

--
-- Table structure for table `ai_model_versions`
--

DROP TABLE IF EXISTS `ai_model_versions`;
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

--
-- Dumping data for table `ai_model_versions`
--

LOCK TABLES `ai_model_versions` WRITE;
/*!40000 ALTER TABLE `ai_model_versions` DISABLE KEYS */;
INSERT INTO `ai_model_versions` VALUES (1,1,'tiny.en-local-v1','faster-whisper:tiny.en',NULL,'retired','2026-08-23 18:55:20.099'),(2,2,'qwen3-vl:2b-instruct-local-v1','ollama:qwen3-vl:2b-instruct',NULL,'production','2026-08-23 18:55:20.106'),(3,3,'rules-v1','builtin:cliprank-rules-v1',NULL,'production','2026-08-23 18:55:20.109'),(4,1,'small.en-local-v1','faster-whisper:small.en',NULL,'production','2026-08-23 21:46:37.476');
/*!40000 ALTER TABLE `ai_model_versions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `ai_models`
--

DROP TABLE IF EXISTS `ai_models`;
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

--
-- Dumping data for table `ai_models`
--

LOCK TABLES `ai_models` WRITE;
/*!40000 ALTER TABLE `ai_models` DISABLE KEYS */;
INSERT INTO `ai_models` VALUES (1,'faster-whisper','Faster Whisper','speech'),(2,'qwen3-vl-local','Qwen3 VL local','multimodal'),(3,'cliprank-rules','ClipRank rule baseline','ranking');
/*!40000 ALTER TABLE `ai_models` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `analysis_runs`
--

DROP TABLE IF EXISTS `analysis_runs`;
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
) ENGINE=InnoDB AUTO_INCREMENT=81 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `analysis_runs`
--

LOCK TABLES `analysis_runs` WRITE;
/*!40000 ALTER TABLE `analysis_runs` DISABLE KEYS */;
INSERT INTO `analysis_runs` VALUES (1,1,1,2,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 12:56:22.289','2026-08-23 12:56:22.289'),(2,2,2,3,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 13:04:14.948','2026-08-23 13:04:14.948'),(3,3,3,4,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 13:10:13.994','2026-08-23 13:10:13.994'),(4,3,3,10,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 14:07:41.155','2026-08-23 14:07:41.155'),(5,2,2,12,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:15:24.168','2026-08-23 15:15:24.168'),(6,4,4,13,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 15:16:45.892','2026-08-23 15:16:45.892'),(7,4,4,13,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:16:46.242','2026-08-23 15:16:46.242'),(8,4,4,13,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:16:46.253','2026-08-23 15:16:46.253'),(9,6,5,14,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 15:22:57.086','2026-08-23 15:22:57.086'),(10,6,5,14,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:22:57.241','2026-08-23 15:22:57.241'),(11,6,5,14,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:22:57.243','2026-08-23 15:22:57.243'),(12,8,6,15,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 15:23:41.616','2026-08-23 15:23:41.616'),(13,8,6,15,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:23:41.770','2026-08-23 15:23:41.770'),(14,8,6,15,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:23:41.772','2026-08-23 15:23:41.772'),(15,8,6,16,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:23:45.500','2026-08-23 15:23:45.500'),(16,10,7,17,1,NULL,NULL,'transcript-v1','succeeded','2026-08-23 15:24:21.163','2026-08-23 15:24:21.163'),(17,10,7,17,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:24:21.328','2026-08-23 15:24:21.328'),(18,10,7,17,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:24:21.332','2026-08-23 15:24:21.332'),(19,10,7,18,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:24:24.761','2026-08-23 15:24:24.761'),(20,12,8,20,1,4,NULL,'transcript-v2','succeeded','2026-08-23 15:55:47.207','2026-08-23 15:55:47.207'),(21,12,8,20,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:55:47.354','2026-08-23 15:55:47.354'),(22,12,8,20,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:55:47.356','2026-08-23 15:55:47.356'),(23,12,8,21,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:55:50.406','2026-08-23 15:55:50.406'),(24,14,9,22,1,4,NULL,'transcript-v2','succeeded','2026-08-23 15:56:39.728','2026-08-23 15:56:39.728'),(25,14,9,22,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:56:40.471','2026-08-23 15:56:40.471'),(26,14,9,22,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:56:40.479','2026-08-23 15:56:40.479'),(27,14,9,23,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:56:43.708','2026-08-23 15:56:43.708'),(28,16,10,24,1,4,NULL,'transcript-v2','succeeded','2026-08-23 15:57:10.902','2026-08-23 15:57:10.902'),(29,16,10,24,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:57:11.634','2026-08-23 15:57:11.634'),(30,16,10,24,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:57:11.647','2026-08-23 15:57:11.647'),(31,16,10,25,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:57:14.878','2026-08-23 15:57:14.878'),(32,18,11,26,1,4,NULL,'transcript-v2','succeeded','2026-08-23 15:57:40.213','2026-08-23 15:57:40.213'),(33,18,11,26,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 15:57:40.371','2026-08-23 15:57:40.371'),(34,18,11,26,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 15:57:40.373','2026-08-23 15:57:40.373'),(35,18,11,27,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 15:57:43.495','2026-08-23 15:57:43.495'),(36,19,16,28,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:41:07.701','2026-08-23 17:41:07.701'),(37,19,16,28,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:41:09.650','2026-08-23 17:41:09.650'),(38,19,16,28,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:41:09.654','2026-08-23 17:41:09.654'),(39,23,NULL,29,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:41:44.985','2026-08-23 17:41:44.985'),(40,23,NULL,29,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:41:45.157','2026-08-23 17:41:45.157'),(41,23,NULL,29,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:41:45.159','2026-08-23 17:41:45.159'),(42,25,25,30,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:43:54.602','2026-08-23 17:43:54.602'),(43,25,25,30,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:43:55.829','2026-08-23 17:43:55.829'),(44,25,25,30,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:43:55.831','2026-08-23 17:43:55.831'),(45,27,29,31,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:44:25.285','2026-08-23 17:44:25.285'),(46,27,29,31,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:44:25.501','2026-08-23 17:44:25.501'),(47,27,29,31,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:44:25.502','2026-08-23 17:44:25.502'),(48,30,32,32,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:45:28.426','2026-08-23 17:45:28.426'),(49,30,32,32,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:45:29.436','2026-08-23 17:45:29.436'),(50,30,32,32,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:45:29.438','2026-08-23 17:45:29.438'),(51,30,32,33,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 17:45:32.856','2026-08-23 17:45:32.856'),(52,32,33,34,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:46:02.190','2026-08-23 17:46:02.190'),(53,32,33,34,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:46:02.361','2026-08-23 17:46:02.361'),(54,32,33,34,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:46:02.362','2026-08-23 17:46:02.362'),(55,32,33,35,4,NULL,NULL,'music-beat-v1','succeeded','2026-08-23 17:46:05.534','2026-08-23 17:46:05.534'),(56,33,35,36,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:56:24.529','2026-08-23 17:56:24.529'),(57,33,35,36,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:56:25.458','2026-08-23 17:56:25.458'),(58,33,35,36,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:56:25.460','2026-08-23 17:56:25.460'),(59,35,39,37,1,4,NULL,'transcript-v2','succeeded','2026-08-23 17:56:46.828','2026-08-23 17:56:46.828'),(60,35,39,37,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 17:56:47.243','2026-08-23 17:56:47.243'),(61,35,39,37,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 17:56:47.245','2026-08-23 17:56:47.245'),(62,37,43,38,1,4,NULL,'transcript-v2','succeeded','2026-08-23 18:32:09.979','2026-08-23 18:32:09.979'),(63,37,43,38,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:32:11.033','2026-08-23 18:32:11.033'),(64,37,43,38,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:32:11.035','2026-08-23 18:32:11.035'),(65,37,42,39,1,4,NULL,'transcript-v2','succeeded','2026-08-23 18:32:16.797','2026-08-23 18:32:16.797'),(66,37,42,39,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:32:16.941','2026-08-23 18:32:16.941'),(67,37,42,39,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:32:16.943','2026-08-23 18:32:16.943'),(68,37,43,40,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:32:19.850','2026-08-23 18:32:19.850'),(69,37,43,40,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:32:19.851','2026-08-23 18:32:19.851'),(70,42,51,41,1,4,NULL,'transcript-v2','succeeded','2026-08-23 18:32:55.776','2026-08-23 18:32:55.776'),(71,42,51,41,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:32:55.956','2026-08-23 18:32:55.956'),(72,42,51,41,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:32:55.960','2026-08-23 18:32:55.960'),(73,44,55,42,1,4,NULL,'transcript-v2','succeeded','2026-08-23 18:41:13.647','2026-08-23 18:41:13.647'),(74,44,55,42,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:41:14.381','2026-08-23 18:41:14.381'),(75,44,55,42,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:41:14.382','2026-08-23 18:41:14.382'),(76,44,54,43,1,4,NULL,'transcript-v2','succeeded','2026-08-23 18:41:18.113','2026-08-23 18:41:18.113'),(77,44,54,43,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:41:18.262','2026-08-23 18:41:18.262'),(78,44,54,43,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:41:18.263','2026-08-23 18:41:18.263'),(79,44,55,44,2,NULL,NULL,'shots-v1','succeeded','2026-08-23 18:41:19.500','2026-08-23 18:41:19.500'),(80,44,55,44,3,NULL,NULL,'audio-events-v1','succeeded','2026-08-23 18:41:19.501','2026-08-23 18:41:19.501');
/*!40000 ALTER TABLE `analysis_runs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `analysis_types`
--

DROP TABLE IF EXISTS `analysis_types`;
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

--
-- Dumping data for table `analysis_types`
--

LOCK TABLES `analysis_types` WRITE;
/*!40000 ALTER TABLE `analysis_types` DISABLE KEYS */;
INSERT INTO `analysis_types` VALUES (1,'transcript','Transcript'),(2,'shots','Scene and shot detection'),(3,'audio_events','Audio events'),(4,'music','Music and beats'),(5,'niche','Niche classification'),(6,'narrative','Narrative understanding');
/*!40000 ALTER TABLE `analysis_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `approval_requests`
--

DROP TABLE IF EXISTS `approval_requests`;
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

--
-- Dumping data for table `approval_requests`
--

LOCK TABLES `approval_requests` WRITE;
/*!40000 ALTER TABLE `approval_requests` DISABLE KEYS */;
INSERT INTO `approval_requests` VALUES (1,3,1,1,'approved','2026-08-23 14:22:24.416','2026-08-23 14:22:24.494'),(2,8,8,9,'approved','2026-08-23 15:23:44.383','2026-08-23 15:23:44.422'),(3,10,12,13,'approved','2026-08-23 15:24:23.600','2026-08-23 15:24:23.628'),(4,12,16,17,'approved','2026-08-23 15:55:49.171','2026-08-23 15:55:49.228'),(5,14,20,21,'approved','2026-08-23 15:56:42.569','2026-08-23 15:56:42.626'),(6,16,24,25,'approved','2026-08-23 15:57:13.934','2026-08-23 15:57:13.972'),(7,18,28,29,'approved','2026-08-23 15:57:42.287','2026-08-23 15:57:42.323'),(8,30,40,41,'approved','2026-08-23 17:45:31.837','2026-08-23 17:45:31.871'),(9,32,44,45,'approved','2026-08-23 17:46:04.222','2026-08-23 17:46:04.277');
/*!40000 ALTER TABLE `approval_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `asset_kinds`
--

DROP TABLE IF EXISTS `asset_kinds`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `asset_kinds` (
  `asset_kind_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `kind_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`asset_kind_id`),
  UNIQUE KEY `kind_key` (`kind_key`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `asset_kinds`
--

LOCK TABLES `asset_kinds` WRITE;
/*!40000 ALTER TABLE `asset_kinds` DISABLE KEYS */;
INSERT INTO `asset_kinds` VALUES (1,'source_video','Source video'),(2,'music','Music'),(3,'voiceover','Voice-over'),(4,'image','Image'),(5,'logo','Logo'),(6,'font','Font'),(7,'render','Render'),(8,'thumbnail','Thumbnail'),(9,'caption_file','Caption file');
/*!40000 ALTER TABLE `asset_kinds` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `asset_roles`
--

DROP TABLE IF EXISTS `asset_roles`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `asset_roles` (
  `asset_role_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `role_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`asset_role_id`),
  UNIQUE KEY `role_key` (`role_key`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `asset_roles`
--

LOCK TABLES `asset_roles` WRITE;
/*!40000 ALTER TABLE `asset_roles` DISABLE KEYS */;
INSERT INTO `asset_roles` VALUES (1,'primary_source','Primary source'),(2,'supporting_source','Supporting source'),(3,'music_bed','Music bed'),(4,'b_roll','B-roll'),(5,'brand','Brand asset'),(6,'output','Output');
/*!40000 ALTER TABLE `asset_roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audio_events`
--

DROP TABLE IF EXISTS `audio_events`;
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
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audio_events`
--

LOCK TABLES `audio_events` WRITE;
/*!40000 ALTER TABLE `audio_events` DISABLE KEYS */;
INSERT INTO `audio_events` VALUES (1,8,'silence',1800,2200,0.85000,0.26667),(2,11,'silence',1800,2200,0.85000,0.26667),(3,14,'silence',1800,2200,0.85000,0.26667),(4,18,'silence',1800,2200,0.85000,0.26667),(5,22,'silence',1800,2200,0.85000,0.26667),(6,26,'silence',1800,2200,0.85000,0.26667),(7,30,'silence',1800,2200,0.85000,0.26667),(8,34,'silence',1800,2200,0.85000,0.26667),(9,38,'silence',1800,2200,0.85000,0.26667),(10,41,'silence',1800,2200,0.85000,0.26667),(11,50,'silence',1800,2200,0.85000,0.26667),(12,54,'silence',1800,2200,0.85000,0.26667),(13,67,'silence',1800,2200,0.85000,0.26667),(14,78,'silence',1800,2200,0.85000,0.26667);
/*!40000 ALTER TABLE `audio_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `batch_generation_items`
--

DROP TABLE IF EXISTS `batch_generation_items`;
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

--
-- Dumping data for table `batch_generation_items`
--

LOCK TABLES `batch_generation_items` WRITE;
/*!40000 ALTER TABLE `batch_generation_items` DISABLE KEYS */;
INSERT INTO `batch_generation_items` VALUES (1,37,42,0,39,23),(1,37,43,1,40,24),(2,44,54,0,43,27),(2,44,55,1,44,28);
/*!40000 ALTER TABLE `batch_generation_items` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `batch_generation_requests`
--

DROP TABLE IF EXISTS `batch_generation_requests`;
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
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `batch_generation_requests`
--

LOCK TABLES `batch_generation_requests` WRITE;
/*!40000 ALTER TABLE `batch_generation_requests` DISABLE KEYS */;
INSERT INTO `batch_generation_requests` VALUES (1,43,37,52,'valid-batch-1787509609403',5,'queued','2026-08-23 18:26:52.746'),(2,49,44,58,'valid-batch-1787509982494',5,'queued','2026-08-23 18:33:04.131');
/*!40000 ALTER TABLE `batch_generation_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `beat_events`
--

DROP TABLE IF EXISTS `beat_events`;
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

--
-- Dumping data for table `beat_events`
--

LOCK TABLES `beat_events` WRITE;
/*!40000 ALTER TABLE `beat_events` DISABLE KEYS */;
INSERT INTO `beat_events` VALUES (1,1,1,499,1,1,0.88628,1),(2,1,2,998,1,2,0.76539,0),(3,1,3,1497,1,3,0.65098,0),(4,1,4,1995,1,4,0.54625,0),(5,1,5,2504,2,1,0.57027,1),(6,1,6,3003,2,2,0.69093,0),(7,1,7,3502,2,3,0.80342,0),(8,1,8,4001,2,4,0.90578,0),(9,1,9,4500,3,1,0.97243,1),(10,1,10,4999,3,2,0.85462,0),(11,1,11,5498,3,3,0.74920,0),(12,1,12,5996,3,4,0.63615,0),(13,1,13,6495,4,1,0.51544,1),(14,1,14,7004,4,2,0.60174,0),(15,1,15,7503,4,3,0.70472,0),(16,1,16,8002,4,4,0.81824,0),(17,1,17,8501,5,1,0.93804,1),(18,1,18,9000,5,2,0.95079,0),(19,1,19,9498,5,3,0.84214,0),(20,1,20,9997,5,4,0.72228,0),(21,1,21,10496,6,1,0.60420,1),(22,1,22,11005,6,2,0.50383,0),(23,1,23,11504,6,3,0.61370,0),(24,1,24,12003,6,4,0.73364,0),(25,1,25,12502,7,1,0.85010,1),(26,1,26,13000,7,2,0.95190,0),(27,1,27,13499,7,3,0.92951,0),(28,1,28,13998,7,4,0.80932,0),(29,1,29,14497,8,1,0.69978,1),(30,2,1,499,1,1,0.88628,1),(31,2,2,998,1,2,0.76539,0),(32,2,3,1497,1,3,0.65098,0),(33,2,4,1995,1,4,0.54625,0),(34,2,5,2504,2,1,0.57027,1),(35,2,6,3003,2,2,0.69093,0),(36,2,7,3502,2,3,0.80342,0),(37,2,8,4001,2,4,0.90578,0),(38,2,9,4500,3,1,0.97243,1),(39,2,10,4999,3,2,0.85462,0),(40,2,11,5498,3,3,0.74920,0),(41,2,12,5996,3,4,0.63615,0),(42,2,13,6495,4,1,0.51544,1),(43,2,14,7004,4,2,0.60174,0),(44,2,15,7503,4,3,0.70472,0),(45,2,16,8002,4,4,0.81824,0),(46,2,17,8501,5,1,0.93804,1),(47,2,18,9000,5,2,0.95079,0),(48,2,19,9498,5,3,0.84214,0),(49,2,20,9997,5,4,0.72228,0),(50,2,21,10496,6,1,0.60420,1),(51,2,22,11005,6,2,0.50383,0),(52,2,23,11504,6,3,0.61370,0),(53,2,24,12003,6,4,0.73364,0),(54,2,25,12502,7,1,0.85010,1),(55,2,26,13000,7,2,0.95190,0),(56,2,27,13499,7,3,0.92951,0),(57,2,28,13998,7,4,0.80932,0),(58,2,29,14497,8,1,0.69978,1),(59,3,1,499,1,1,0.88628,1),(60,3,2,998,1,2,0.76539,0),(61,3,3,1497,1,3,0.65098,0),(62,3,4,1995,1,4,0.54625,0),(63,3,5,2504,2,1,0.57027,1),(64,3,6,3003,2,2,0.69093,0),(65,3,7,3502,2,3,0.80342,0),(66,3,8,4001,2,4,0.90578,0),(67,3,9,4500,3,1,0.97243,1),(68,3,10,4999,3,2,0.85462,0),(69,3,11,5498,3,3,0.74920,0),(70,3,12,5996,3,4,0.63615,0),(71,3,13,6495,4,1,0.51544,1),(72,3,14,7004,4,2,0.60174,0),(73,3,15,7503,4,3,0.70472,0),(74,3,16,8002,4,4,0.81824,0),(75,3,17,8501,5,1,0.93804,1),(76,3,18,9000,5,2,0.95079,0),(77,3,19,9498,5,3,0.84214,0),(78,3,20,9997,5,4,0.72228,0),(79,3,21,10496,6,1,0.60420,1),(80,3,22,11005,6,2,0.50383,0),(81,3,23,11504,6,3,0.61370,0),(82,3,24,12003,6,4,0.73364,0),(83,3,25,12502,7,1,0.85010,1),(84,3,26,13000,7,2,0.95190,0),(85,3,27,13499,7,3,0.92951,0),(86,3,28,13998,7,4,0.80932,0),(87,3,29,14497,8,1,0.69978,1),(88,4,1,499,1,1,0.88628,1),(89,4,2,998,1,2,0.76539,0),(90,4,3,1497,1,3,0.65098,0),(91,4,4,1995,1,4,0.54625,0),(92,4,5,2504,2,1,0.57027,1),(93,4,6,3003,2,2,0.69093,0),(94,4,7,3502,2,3,0.80342,0),(95,4,8,4001,2,4,0.90578,0),(96,4,9,4500,3,1,0.97243,1),(97,4,10,4999,3,2,0.85462,0),(98,4,11,5498,3,3,0.74920,0),(99,4,12,5996,3,4,0.63615,0),(100,4,13,6495,4,1,0.51544,1),(101,4,14,7004,4,2,0.60174,0),(102,4,15,7503,4,3,0.70472,0),(103,4,16,8002,4,4,0.81824,0),(104,4,17,8501,5,1,0.93804,1),(105,4,18,9000,5,2,0.95079,0),(106,4,19,9498,5,3,0.84214,0),(107,4,20,9997,5,4,0.72228,0),(108,4,21,10496,6,1,0.60420,1),(109,4,22,11005,6,2,0.50383,0),(110,4,23,11504,6,3,0.61370,0),(111,4,24,12003,6,4,0.73364,0),(112,4,25,12502,7,1,0.85010,1),(113,4,26,13000,7,2,0.95190,0),(114,4,27,13499,7,3,0.92951,0),(115,4,28,13998,7,4,0.80932,0),(116,4,29,14497,8,1,0.69978,1),(117,5,1,499,1,1,0.88628,1),(118,5,2,998,1,2,0.76539,0),(119,5,3,1497,1,3,0.65098,0),(120,5,4,1995,1,4,0.54625,0),(121,5,5,2504,2,1,0.57027,1),(122,5,6,3003,2,2,0.69093,0),(123,5,7,3502,2,3,0.80342,0),(124,5,8,4001,2,4,0.90578,0),(125,5,9,4500,3,1,0.97243,1),(126,5,10,4999,3,2,0.85462,0),(127,5,11,5498,3,3,0.74920,0),(128,5,12,5996,3,4,0.63615,0),(129,5,13,6495,4,1,0.51544,1),(130,5,14,7004,4,2,0.60174,0),(131,5,15,7503,4,3,0.70472,0),(132,5,16,8002,4,4,0.81824,0),(133,5,17,8501,5,1,0.93804,1),(134,5,18,9000,5,2,0.95079,0),(135,5,19,9498,5,3,0.84214,0),(136,5,20,9997,5,4,0.72228,0),(137,5,21,10496,6,1,0.60420,1),(138,5,22,11005,6,2,0.50383,0),(139,5,23,11504,6,3,0.61370,0),(140,5,24,12003,6,4,0.73364,0),(141,5,25,12502,7,1,0.85010,1),(142,5,26,13000,7,2,0.95190,0),(143,5,27,13499,7,3,0.92951,0),(144,5,28,13998,7,4,0.80932,0),(145,5,29,14497,8,1,0.69978,1),(146,6,1,499,1,1,0.88628,1),(147,6,2,998,1,2,0.76539,0),(148,6,3,1497,1,3,0.65098,0),(149,6,4,1995,1,4,0.54625,0),(150,6,5,2504,2,1,0.57027,1),(151,6,6,3003,2,2,0.69093,0),(152,6,7,3502,2,3,0.80342,0),(153,6,8,4001,2,4,0.90578,0),(154,6,9,4500,3,1,0.97243,1),(155,6,10,4999,3,2,0.85462,0),(156,6,11,5498,3,3,0.74920,0),(157,6,12,5996,3,4,0.63615,0),(158,6,13,6495,4,1,0.51544,1),(159,6,14,7004,4,2,0.60174,0),(160,6,15,7503,4,3,0.70472,0),(161,6,16,8002,4,4,0.81824,0),(162,6,17,8501,5,1,0.93804,1),(163,6,18,9000,5,2,0.95079,0),(164,6,19,9498,5,3,0.84214,0),(165,6,20,9997,5,4,0.72228,0),(166,6,21,10496,6,1,0.60420,1),(167,6,22,11005,6,2,0.50383,0),(168,6,23,11504,6,3,0.61370,0),(169,6,24,12003,6,4,0.73364,0),(170,6,25,12502,7,1,0.85010,1),(171,6,26,13000,7,2,0.95190,0),(172,6,27,13499,7,3,0.92951,0),(173,6,28,13998,7,4,0.80932,0),(174,6,29,14497,8,1,0.69978,1),(175,7,1,499,1,1,0.88628,1),(176,7,2,998,1,2,0.76539,0),(177,7,3,1497,1,3,0.65098,0),(178,7,4,1995,1,4,0.54625,0),(179,7,5,2504,2,1,0.57027,1),(180,7,6,3003,2,2,0.69093,0),(181,7,7,3502,2,3,0.80342,0),(182,7,8,4001,2,4,0.90578,0),(183,7,9,4500,3,1,0.97243,1),(184,7,10,4999,3,2,0.85462,0),(185,7,11,5498,3,3,0.74920,0),(186,7,12,5996,3,4,0.63615,0),(187,7,13,6495,4,1,0.51544,1),(188,7,14,7004,4,2,0.60174,0),(189,7,15,7503,4,3,0.70472,0),(190,7,16,8002,4,4,0.81824,0),(191,7,17,8501,5,1,0.93804,1),(192,7,18,9000,5,2,0.95079,0),(193,7,19,9498,5,3,0.84214,0),(194,7,20,9997,5,4,0.72228,0),(195,7,21,10496,6,1,0.60420,1),(196,7,22,11005,6,2,0.50383,0),(197,7,23,11504,6,3,0.61370,0),(198,7,24,12003,6,4,0.73364,0),(199,7,25,12502,7,1,0.85010,1),(200,7,26,13000,7,2,0.95190,0),(201,7,27,13499,7,3,0.92951,0),(202,7,28,13998,7,4,0.80932,0),(203,7,29,14497,8,1,0.69978,1),(204,8,1,499,1,1,0.88628,1),(205,8,2,998,1,2,0.76539,0),(206,8,3,1497,1,3,0.65098,0),(207,8,4,1995,1,4,0.54625,0),(208,8,5,2504,2,1,0.57027,1),(209,8,6,3003,2,2,0.69093,0),(210,8,7,3502,2,3,0.80342,0),(211,8,8,4001,2,4,0.90578,0),(212,8,9,4500,3,1,0.97243,1),(213,8,10,4999,3,2,0.85462,0),(214,8,11,5498,3,3,0.74920,0),(215,8,12,5996,3,4,0.63615,0),(216,8,13,6495,4,1,0.51544,1),(217,8,14,7004,4,2,0.60174,0),(218,8,15,7503,4,3,0.70472,0),(219,8,16,8002,4,4,0.81824,0),(220,8,17,8501,5,1,0.93804,1),(221,8,18,9000,5,2,0.95079,0),(222,8,19,9498,5,3,0.84214,0),(223,8,20,9997,5,4,0.72228,0),(224,8,21,10496,6,1,0.60420,1),(225,8,22,11005,6,2,0.50383,0),(226,8,23,11504,6,3,0.61370,0),(227,8,24,12003,6,4,0.73364,0),(228,8,25,12502,7,1,0.85010,1),(229,8,26,13000,7,2,0.95190,0),(230,8,27,13499,7,3,0.92951,0),(231,8,28,13998,7,4,0.80932,0),(232,8,29,14497,8,1,0.69978,1),(233,9,1,499,1,1,0.88628,1),(234,9,2,998,1,2,0.76539,0),(235,9,3,1497,1,3,0.65098,0),(236,9,4,1995,1,4,0.54625,0),(237,9,5,2504,2,1,0.57027,1),(238,9,6,3003,2,2,0.69093,0),(239,9,7,3502,2,3,0.80342,0),(240,9,8,4001,2,4,0.90578,0),(241,9,9,4500,3,1,0.97243,1),(242,9,10,4999,3,2,0.85462,0),(243,9,11,5498,3,3,0.74920,0),(244,9,12,5996,3,4,0.63615,0),(245,9,13,6495,4,1,0.51544,1),(246,9,14,7004,4,2,0.60174,0),(247,9,15,7503,4,3,0.70472,0),(248,9,16,8002,4,4,0.81824,0),(249,9,17,8501,5,1,0.93804,1),(250,9,18,9000,5,2,0.95079,0),(251,9,19,9498,5,3,0.84214,0),(252,9,20,9997,5,4,0.72228,0),(253,9,21,10496,6,1,0.60420,1),(254,9,22,11005,6,2,0.50383,0),(255,9,23,11504,6,3,0.61370,0),(256,9,24,12003,6,4,0.73364,0),(257,9,25,12502,7,1,0.85010,1),(258,9,26,13000,7,2,0.95190,0),(259,9,27,13499,7,3,0.92951,0),(260,9,28,13998,7,4,0.80932,0),(261,9,29,14497,8,1,0.69978,1),(262,10,1,499,1,1,0.88628,1),(263,10,2,998,1,2,0.76539,0),(264,10,3,1497,1,3,0.65098,0),(265,10,4,1995,1,4,0.54625,0),(266,10,5,2504,2,1,0.57027,1),(267,10,6,3003,2,2,0.69093,0),(268,10,7,3502,2,3,0.80342,0),(269,10,8,4001,2,4,0.90578,0),(270,10,9,4500,3,1,0.97243,1),(271,10,10,4999,3,2,0.85462,0),(272,10,11,5498,3,3,0.74920,0),(273,10,12,5996,3,4,0.63615,0),(274,10,13,6495,4,1,0.51544,1),(275,10,14,7004,4,2,0.60174,0),(276,10,15,7503,4,3,0.70472,0),(277,10,16,8002,4,4,0.81824,0),(278,10,17,8501,5,1,0.93804,1),(279,10,18,9000,5,2,0.95079,0),(280,10,19,9498,5,3,0.84214,0),(281,10,20,9997,5,4,0.72228,0),(282,10,21,10496,6,1,0.60420,1),(283,10,22,11005,6,2,0.50383,0),(284,10,23,11504,6,3,0.61370,0),(285,10,24,12003,6,4,0.73364,0),(286,10,25,12502,7,1,0.85010,1),(287,10,26,13000,7,2,0.95190,0),(288,10,27,13499,7,3,0.92951,0),(289,10,28,13998,7,4,0.80932,0),(290,10,29,14497,8,1,0.69978,1);
/*!40000 ALTER TABLE `beat_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `beat_sync_events`
--

DROP TABLE IF EXISTS `beat_sync_events`;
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

--
-- Dumping data for table `beat_sync_events`
--

LOCK TABLES `beat_sync_events` WRITE;
/*!40000 ALTER TABLE `beat_sync_events` DISABLE KEYS */;
INSERT INTO `beat_sync_events` VALUES (1,1,1,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(2,1,9,4,4500,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(3,1,17,4,8501,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(4,1,25,4,12502,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(5,1,29,4,14497,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(6,2,1,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(7,2,9,4,4500,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(8,2,17,4,8501,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(9,2,25,4,12502,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(10,2,29,4,14497,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(11,3,30,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(12,4,59,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(13,5,88,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(14,6,1,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(15,6,9,4,4500,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(16,6,17,4,8501,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(17,6,25,4,12502,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(18,6,29,4,14497,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(19,7,117,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(20,8,146,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(21,9,175,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(22,10,204,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(23,11,233,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits'),(24,12,262,4,499,'apply',NULL,'Strong beat selected within density and speech-readability limits');
/*!40000 ALTER TABLE `beat_sync_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `beat_sync_feedback`
--

DROP TABLE IF EXISTS `beat_sync_feedback`;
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

--
-- Dumping data for table `beat_sync_feedback`
--

LOCK TABLES `beat_sync_feedback` WRITE;
/*!40000 ALTER TABLE `beat_sync_feedback` DISABLE KEYS */;
/*!40000 ALTER TABLE `beat_sync_feedback` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `beat_sync_plans`
--

DROP TABLE IF EXISTS `beat_sync_plans`;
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

--
-- Dumping data for table `beat_sync_plans`
--

LOCK TABLES `beat_sync_plans` WRITE;
/*!40000 ALTER TABLE `beat_sync_plans` DISABLE KEYS */;
INSERT INTO `beat_sync_plans` VALUES (1,9,1,NULL,'high',700,3,1,1,'applied','2026-08-23 14:07:41.173'),(2,10,1,NULL,'high',700,3,1,1,'applied','2026-08-23 14:14:53.294'),(3,11,2,NULL,'high',700,3,1,1,'applied','2026-08-23 15:15:24.195'),(4,15,3,NULL,'high',700,3,1,1,'applied','2026-08-23 15:23:45.515'),(5,17,4,NULL,'high',700,3,1,1,'applied','2026-08-23 15:24:24.772'),(6,18,1,NULL,'high',700,3,1,1,'applied','2026-08-23 15:54:57.656'),(7,20,5,NULL,'high',700,3,1,1,'applied','2026-08-23 15:55:50.414'),(8,22,6,NULL,'high',700,3,1,1,'applied','2026-08-23 15:56:43.727'),(9,24,7,NULL,'high',700,3,1,1,'applied','2026-08-23 15:57:14.896'),(10,26,8,NULL,'high',700,3,1,1,'applied','2026-08-23 15:57:43.509'),(11,32,9,NULL,'high',700,3,1,1,'applied','2026-08-23 17:45:32.867'),(12,34,10,NULL,'high',700,3,1,1,'applied','2026-08-23 17:46:05.542');
/*!40000 ALTER TABLE `beat_sync_plans` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `brand_assets`
--

DROP TABLE IF EXISTS `brand_assets`;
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

--
-- Dumping data for table `brand_assets`
--

LOCK TABLES `brand_assets` WRITE;
/*!40000 ALTER TABLE `brand_assets` DISABLE KEYS */;
/*!40000 ALTER TABLE `brand_assets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `brand_kits`
--

DROP TABLE IF EXISTS `brand_kits`;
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

--
-- Dumping data for table `brand_kits`
--

LOCK TABLES `brand_kits` WRITE;
/*!40000 ALTER TABLE `brand_kits` DISABLE KEYS */;
/*!40000 ALTER TABLE `brand_kits` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `candidate_feedback`
--

DROP TABLE IF EXISTS `candidate_feedback`;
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

--
-- Dumping data for table `candidate_feedback`
--

LOCK TABLES `candidate_feedback` WRITE;
/*!40000 ALTER TABLE `candidate_feedback` DISABLE KEYS */;
INSERT INTO `candidate_feedback` VALUES (1,5,'liked'),(2,2,'liked'),(3,2,'disliked'),(4,8,'liked'),(6,9,'liked'),(8,10,'liked'),(10,11,'liked'),(12,12,'liked'),(14,13,'liked'),(16,18,'liked'),(18,19,'liked');
/*!40000 ALTER TABLE `candidate_feedback` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `candidate_hooks`
--

DROP TABLE IF EXISTS `candidate_hooks`;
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
) ENGINE=InnoDB AUTO_INCREMENT=38 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `candidate_hooks`
--

LOCK TABLES `candidate_hooks` WRITE;
/*!40000 ALTER TABLE `candidate_hooks` DISABLE KEYS */;
INSERT INTO `candidate_hooks` VALUES (1,1,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(2,2,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(3,3,NULL,'People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores I\'ve made millions of dollars with drugs I\'ve been in for more hundreds of thousands of dollars with air I\'ve come to',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','Transcript-grounded fallback candidate.'),(4,4,NULL,'People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores I\'ve made millions of dollars with drugs I\'ve been in for more hundreds of thousands of dollars with air I\'ve come to',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','Transcript-grounded fallback candidate.'),(5,5,NULL,'People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','The video begins with a strong hook that immediately captures attention and sets the stage for a discussion on a lucrative business opportunity. The content is focused on a specific, profitable method that could be appealing to viewers interested in income generation and entrepreneurship.'),(6,2,NULL,'A complete visual preview—with every claim grounded.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(7,6,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(8,7,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(9,8,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(10,8,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(11,9,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(12,9,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(13,10,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(14,10,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(15,11,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(16,11,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(17,12,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(18,12,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(19,13,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(20,13,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(21,14,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(22,15,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(23,16,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(24,17,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(25,18,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(26,18,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(27,19,NULL,'A quick look at this video.',0,0,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(28,19,NULL,'A grounded visual preview for the audit.',0,1,'User-authored hook; source grounding remains user responsibility.','Edited in takeclipps editor'),(29,20,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(30,21,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(31,22,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(32,23,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(33,24,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(34,25,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(35,26,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(36,27,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.'),(37,28,NULL,'A quick look at this video.',0,1,'Validated against transcript evidence or explicitly marked as no-speech preview.','No speech was detected, so no claims were generated.');
/*!40000 ALTER TABLE `candidate_hooks` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `candidate_scores`
--

DROP TABLE IF EXISTS `candidate_scores`;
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

--
-- Dumping data for table `candidate_scores`
--

LOCK TABLES `candidate_scores` WRITE;
/*!40000 ALTER TABLE `candidate_scores` DISABLE KEYS */;
INSERT INTO `candidate_scores` VALUES (1,1,76.800,1.000,'Rule baseline v1'),(1,2,75.600,1.000,'Rule baseline v1'),(1,3,76.200,1.000,'Rule baseline v1'),(1,4,81.000,1.000,'Rule baseline v1'),(1,5,78.000,1.000,'Rule baseline v1'),(1,6,92.000,1.000,'Rule baseline v1'),(1,7,96.000,1.000,'Rule baseline v1'),(2,1,76.800,1.000,'Rule baseline v1'),(2,2,75.600,1.000,'Rule baseline v1'),(2,3,76.200,1.000,'Rule baseline v1'),(2,4,81.000,1.000,'Rule baseline v1'),(2,5,78.000,1.000,'Rule baseline v1'),(2,6,92.000,1.000,'Rule baseline v1'),(2,7,96.000,1.000,'Rule baseline v1'),(3,1,88.000,1.000,'Rule baseline v1'),(3,2,91.000,1.000,'Rule baseline v1'),(3,3,94.000,1.000,'Rule baseline v1'),(3,4,88.440,1.000,'Rule baseline v1'),(3,5,78.000,1.000,'Rule baseline v1'),(3,6,92.000,1.000,'Rule baseline v1'),(3,7,96.000,1.000,'Rule baseline v1'),(4,1,88.000,1.000,'Rule baseline v1'),(4,2,91.000,1.000,'Rule baseline v1'),(4,3,94.000,1.000,'Rule baseline v1'),(4,4,88.440,1.000,'Rule baseline v1'),(4,5,78.000,1.000,'Rule baseline v1'),(4,6,92.000,1.000,'Rule baseline v1'),(4,7,96.000,1.000,'Rule baseline v1'),(5,1,87.200,1.000,'Rule baseline v1'),(5,2,91.000,1.000,'Rule baseline v1'),(5,3,91.400,1.000,'Rule baseline v1'),(5,4,87.500,1.000,'Rule baseline v1'),(5,5,78.000,1.000,'Rule baseline v1'),(5,6,92.000,1.000,'Rule baseline v1'),(5,7,96.000,1.000,'Rule baseline v1'),(6,1,76.800,1.000,'Rule baseline v1'),(6,2,75.600,1.000,'Rule baseline v1'),(6,3,76.200,1.000,'Rule baseline v1'),(6,4,82.000,1.000,'Rule baseline v1'),(6,5,78.000,1.000,'Rule baseline v1'),(6,6,92.000,1.000,'Rule baseline v1'),(6,7,96.000,1.000,'Rule baseline v1'),(7,1,76.800,1.000,'Rule baseline v1'),(7,2,75.600,1.000,'Rule baseline v1'),(7,3,76.200,1.000,'Rule baseline v1'),(7,4,82.000,1.000,'Rule baseline v1'),(7,5,78.000,1.000,'Rule baseline v1'),(7,6,92.000,1.000,'Rule baseline v1'),(7,7,96.000,1.000,'Rule baseline v1'),(8,1,76.800,1.000,'Rule baseline v1'),(8,2,75.600,1.000,'Rule baseline v1'),(8,3,76.200,1.000,'Rule baseline v1'),(8,4,82.000,1.000,'Rule baseline v1'),(8,5,78.000,1.000,'Rule baseline v1'),(8,6,92.000,1.000,'Rule baseline v1'),(8,7,96.000,1.000,'Rule baseline v1'),(9,1,76.800,1.000,'Rule baseline v1'),(9,2,75.600,1.000,'Rule baseline v1'),(9,3,76.200,1.000,'Rule baseline v1'),(9,4,82.000,1.000,'Rule baseline v1'),(9,5,78.000,1.000,'Rule baseline v1'),(9,6,92.000,1.000,'Rule baseline v1'),(9,7,96.000,1.000,'Rule baseline v1'),(10,1,76.800,1.000,'Rule baseline v1'),(10,2,75.600,1.000,'Rule baseline v1'),(10,3,76.200,1.000,'Rule baseline v1'),(10,4,82.000,1.000,'Rule baseline v1'),(10,5,78.000,1.000,'Rule baseline v1'),(10,6,92.000,1.000,'Rule baseline v1'),(10,7,96.000,1.000,'Rule baseline v1'),(11,1,76.800,1.000,'Rule baseline v1'),(11,2,75.600,1.000,'Rule baseline v1'),(11,3,76.200,1.000,'Rule baseline v1'),(11,4,82.000,1.000,'Rule baseline v1'),(11,5,78.000,1.000,'Rule baseline v1'),(11,6,92.000,1.000,'Rule baseline v1'),(11,7,96.000,1.000,'Rule baseline v1'),(12,1,76.800,1.000,'Rule baseline v1'),(12,2,75.600,1.000,'Rule baseline v1'),(12,3,76.200,1.000,'Rule baseline v1'),(12,4,82.000,1.000,'Rule baseline v1'),(12,5,78.000,1.000,'Rule baseline v1'),(12,6,92.000,1.000,'Rule baseline v1'),(12,7,96.000,1.000,'Rule baseline v1'),(13,1,76.800,1.000,'Rule baseline v1'),(13,2,75.600,1.000,'Rule baseline v1'),(13,3,76.200,1.000,'Rule baseline v1'),(13,4,82.000,1.000,'Rule baseline v1'),(13,5,78.000,1.000,'Rule baseline v1'),(13,6,92.000,1.000,'Rule baseline v1'),(13,7,96.000,1.000,'Rule baseline v1'),(14,1,76.800,1.000,'Rule baseline v1'),(14,2,75.600,1.000,'Rule baseline v1'),(14,3,76.200,1.000,'Rule baseline v1'),(14,4,82.000,1.000,'Rule baseline v1'),(14,5,78.000,1.000,'Rule baseline v1'),(14,6,92.000,1.000,'Rule baseline v1'),(14,7,96.000,1.000,'Rule baseline v1'),(15,1,76.800,1.000,'Rule baseline v1'),(15,2,75.600,1.000,'Rule baseline v1'),(15,3,76.200,1.000,'Rule baseline v1'),(15,4,82.000,1.000,'Rule baseline v1'),(15,5,78.000,1.000,'Rule baseline v1'),(15,6,92.000,1.000,'Rule baseline v1'),(15,7,96.000,1.000,'Rule baseline v1'),(16,1,76.800,1.000,'Rule baseline v1'),(16,2,75.600,1.000,'Rule baseline v1'),(16,3,76.200,1.000,'Rule baseline v1'),(16,4,81.000,1.000,'Rule baseline v1'),(16,5,78.000,1.000,'Rule baseline v1'),(16,6,92.000,1.000,'Rule baseline v1'),(16,7,96.000,1.000,'Rule baseline v1'),(17,1,76.800,1.000,'Rule baseline v1'),(17,2,75.600,1.000,'Rule baseline v1'),(17,3,76.200,1.000,'Rule baseline v1'),(17,4,81.000,1.000,'Rule baseline v1'),(17,5,78.000,1.000,'Rule baseline v1'),(17,6,92.000,1.000,'Rule baseline v1'),(17,7,96.000,1.000,'Rule baseline v1'),(18,1,76.800,1.000,'Rule baseline v1'),(18,2,75.600,1.000,'Rule baseline v1'),(18,3,76.200,1.000,'Rule baseline v1'),(18,4,82.000,1.000,'Rule baseline v1'),(18,5,78.000,1.000,'Rule baseline v1'),(18,6,92.000,1.000,'Rule baseline v1'),(18,7,96.000,1.000,'Rule baseline v1'),(19,1,76.800,1.000,'Rule baseline v1'),(19,2,75.600,1.000,'Rule baseline v1'),(19,3,76.200,1.000,'Rule baseline v1'),(19,4,82.000,1.000,'Rule baseline v1'),(19,5,78.000,1.000,'Rule baseline v1'),(19,6,92.000,1.000,'Rule baseline v1'),(19,7,96.000,1.000,'Rule baseline v1'),(20,1,76.800,1.000,'Rule baseline v1'),(20,2,75.600,1.000,'Rule baseline v1'),(20,3,76.200,1.000,'Rule baseline v1'),(20,4,81.000,1.000,'Rule baseline v1'),(20,5,78.000,1.000,'Rule baseline v1'),(20,6,92.000,1.000,'Rule baseline v1'),(20,7,96.000,1.000,'Rule baseline v1'),(21,1,76.800,1.000,'Rule baseline v1'),(21,2,75.600,1.000,'Rule baseline v1'),(21,3,76.200,1.000,'Rule baseline v1'),(21,4,81.000,1.000,'Rule baseline v1'),(21,5,78.000,1.000,'Rule baseline v1'),(21,6,92.000,1.000,'Rule baseline v1'),(21,7,96.000,1.000,'Rule baseline v1'),(22,1,76.800,1.000,'Rule baseline v1'),(22,2,75.600,1.000,'Rule baseline v1'),(22,3,76.200,1.000,'Rule baseline v1'),(22,4,81.000,1.000,'Rule baseline v1'),(22,5,78.000,1.000,'Rule baseline v1'),(22,6,92.000,1.000,'Rule baseline v1'),(22,7,96.000,1.000,'Rule baseline v1'),(23,1,76.800,1.000,'Rule baseline v1'),(23,2,75.600,1.000,'Rule baseline v1'),(23,3,76.200,1.000,'Rule baseline v1'),(23,4,82.000,1.000,'Rule baseline v1'),(23,5,78.000,1.000,'Rule baseline v1'),(23,6,92.000,1.000,'Rule baseline v1'),(23,7,96.000,1.000,'Rule baseline v1'),(24,1,76.800,1.000,'Rule baseline v1'),(24,2,75.600,1.000,'Rule baseline v1'),(24,3,76.200,1.000,'Rule baseline v1'),(24,4,81.000,1.000,'Rule baseline v1'),(24,5,78.000,1.000,'Rule baseline v1'),(24,6,92.000,1.000,'Rule baseline v1'),(24,7,96.000,1.000,'Rule baseline v1'),(25,1,76.800,1.000,'Rule baseline v1'),(25,2,75.600,1.000,'Rule baseline v1'),(25,3,76.200,1.000,'Rule baseline v1'),(25,4,81.000,1.000,'Rule baseline v1'),(25,5,78.000,1.000,'Rule baseline v1'),(25,6,92.000,1.000,'Rule baseline v1'),(25,7,96.000,1.000,'Rule baseline v1'),(26,1,76.800,1.000,'Rule baseline v1'),(26,2,75.600,1.000,'Rule baseline v1'),(26,3,76.200,1.000,'Rule baseline v1'),(26,4,81.000,1.000,'Rule baseline v1'),(26,5,78.000,1.000,'Rule baseline v1'),(26,6,92.000,1.000,'Rule baseline v1'),(26,7,96.000,1.000,'Rule baseline v1'),(27,1,76.800,1.000,'Rule baseline v1'),(27,2,75.600,1.000,'Rule baseline v1'),(27,3,76.200,1.000,'Rule baseline v1'),(27,4,82.000,1.000,'Rule baseline v1'),(27,5,78.000,1.000,'Rule baseline v1'),(27,6,92.000,1.000,'Rule baseline v1'),(27,7,96.000,1.000,'Rule baseline v1'),(28,1,76.800,1.000,'Rule baseline v1'),(28,2,75.600,1.000,'Rule baseline v1'),(28,3,76.200,1.000,'Rule baseline v1'),(28,4,81.000,1.000,'Rule baseline v1'),(28,5,78.000,1.000,'Rule baseline v1'),(28,6,92.000,1.000,'Rule baseline v1'),(28,7,96.000,1.000,'Rule baseline v1');
/*!40000 ALTER TABLE `candidate_scores` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `caption_cues`
--

DROP TABLE IF EXISTS `caption_cues`;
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

--
-- Dumping data for table `caption_cues`
--

LOCK TABLES `caption_cues` WRITE;
/*!40000 ALTER TABLE `caption_cues` DISABLE KEYS */;
INSERT INTO `caption_cues` VALUES (1,1,1,1,0,1537,'People are making thousands',NULL,NULL),(2,1,2,1,1537,3074,'of dollars each month',NULL,NULL),(3,1,3,1,3074,4611,'in passive income by',NULL,NULL),(4,1,4,1,4611,6147,'dropshipping products from AI',NULL,NULL),(5,1,5,1,6147,7594,'built Shopify stores I\'ve',NULL,NULL),(6,1,6,2,7594,8771,'made millions of dollars',NULL,NULL),(7,1,7,2,8771,9827,'with drugs I\'ve been',NULL,NULL),(8,1,8,3,9827,10760,'in for more hundreds',NULL,NULL),(9,1,9,3,10760,11693,'of thousands of dollars',NULL,NULL),(10,1,10,3,11693,12667,'with air I\'ve come',NULL,NULL),(11,1,11,4,12667,13680,'to Dallas a date',NULL,NULL),(12,1,12,4,13680,14745,'sector from home Our',NULL,NULL),(13,1,13,5,14745,15000,'dollars',NULL,NULL),(14,2,1,1,0,1153,'People are making',NULL,NULL),(15,2,2,1,1153,2305,'thousands of dollars',NULL,NULL),(16,2,3,1,2305,3458,'each month in',NULL,NULL),(17,2,4,1,3458,4611,'passive income by',NULL,NULL),(18,2,5,1,4611,5763,'dropshipping products from',NULL,NULL),(19,2,6,1,5763,6916,'AI built Shopify',NULL,NULL),(20,2,7,1,6916,7889,'stores I\'ve made',NULL,NULL),(21,2,8,2,7889,8771,'millions of dollars',NULL,NULL),(22,2,9,2,8771,9593,'with drugs I\'ve',NULL,NULL),(23,2,10,3,9593,10293,'been in for',NULL,NULL),(24,2,11,3,10293,10993,'more hundreds of',NULL,NULL),(25,2,12,3,10993,11693,'thousands of dollars',NULL,NULL),(26,2,13,3,11693,12413,'with air I\'ve',NULL,NULL),(27,2,14,4,12413,13173,'come to Dallas',NULL,NULL),(28,2,15,4,13173,13933,'a date sector',NULL,NULL),(29,2,16,4,13933,14745,'from home Our',NULL,NULL),(30,2,17,5,14745,15000,'dollars',NULL,NULL),(31,3,1,1,0,1537,'People are making thousands',NULL,NULL),(32,3,2,1,1537,3074,'of dollars each month',NULL,NULL),(33,3,3,1,3074,4611,'in passive income by',NULL,NULL),(34,3,4,1,4611,6147,'dropshipping products from AI',NULL,NULL),(35,3,5,1,6147,7594,'built Shopify stores I\'ve',NULL,NULL),(36,3,6,2,7594,8771,'made millions of dollars',NULL,NULL),(37,3,7,2,8771,9827,'with drugs I\'ve been',NULL,NULL),(38,3,8,3,9827,10760,'in for more hundreds',NULL,NULL),(39,3,9,3,10760,11693,'of thousands of dollars',NULL,NULL),(40,3,10,3,11693,12667,'with air I\'ve come',NULL,NULL),(41,3,11,4,12667,13680,'to Dallas a date',NULL,NULL),(42,3,12,4,13680,14745,'sector from home Our',NULL,NULL),(43,3,13,5,14745,15000,'dollars',NULL,NULL),(44,4,1,1,0,1537,'People are making thousands',NULL,NULL),(45,4,2,1,1537,3074,'of dollars each month',NULL,NULL),(46,4,3,1,3074,4611,'in passive income by',NULL,NULL),(47,4,4,1,4611,6147,'dropshipping products from AI',NULL,NULL),(48,4,5,1,6147,7594,'built Shopify stores I\'ve',NULL,NULL),(49,4,6,2,7594,8771,'made millions of dollars',NULL,NULL),(50,4,7,2,8771,9827,'with drugs I\'ve been',NULL,NULL),(51,4,8,3,9827,10760,'in for more hundreds',NULL,NULL),(52,4,9,3,10760,11693,'of thousands of dollars',NULL,NULL),(53,4,10,3,11693,12667,'with air I\'ve come',NULL,NULL),(54,4,11,4,12667,13680,'to Dallas a date',NULL,NULL),(55,4,12,4,13680,14745,'sector from home Our',NULL,NULL),(56,4,13,5,14745,15000,'dollars',NULL,NULL),(57,5,1,1,0,1537,'People are making thousands',NULL,NULL),(58,5,2,1,1537,3074,'of dollars each month',NULL,NULL),(59,5,3,1,3074,4611,'in passive income by',NULL,NULL),(60,5,4,1,4611,6147,'dropshipping products from AI',NULL,NULL),(61,5,5,1,6147,7594,'built Shopify stores I\'ve',NULL,NULL),(62,5,6,2,7594,8771,'made millions of dollars',NULL,NULL),(63,5,7,2,8771,9827,'with drugs I\'ve been',NULL,NULL),(64,5,8,3,9827,10760,'in for more hundreds',NULL,NULL),(65,5,9,3,10760,11693,'of thousands of dollars',NULL,NULL),(66,5,10,3,11693,12667,'with air I\'ve come',NULL,NULL),(67,5,11,4,12667,13680,'to Dallas a date',NULL,NULL),(68,5,12,4,13680,14745,'sector from home Our',NULL,NULL),(69,5,13,5,14745,15000,'dollars',NULL,NULL),(70,6,1,1,0,1537,'People are making thousands',0.91502,NULL),(71,6,2,1,1537,3074,'of dollars each month',0.91502,NULL),(72,6,3,1,3074,4611,'in passive income by',0.91502,NULL),(73,6,4,1,4611,6147,'dropshipping products from AI',0.91502,NULL),(74,6,5,1,6147,7594,'-built Shopify stores. I\'ve',0.91502,NULL),(75,6,6,2,7594,8771,'made millions of dollars',0.91502,NULL),(76,6,7,2,8771,9827,'with dropshipping. I\'ve been',0.91502,NULL),(77,6,8,3,9827,10760,'able to make hundreds',0.91502,NULL),(78,6,9,3,10760,11693,'of thousands of dollars',0.91502,NULL),(79,6,10,3,11693,12667,'with AI.',0.91502,NULL),(80,6,11,4,12667,13680,'$500 a day',0.91502,NULL),(81,6,12,4,13680,14745,'working from home',0.91502,NULL),(82,6,13,5,14745,15000,'or even',0.91502,NULL);
/*!40000 ALTER TABLE `caption_cues` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `caption_feedback`
--

DROP TABLE IF EXISTS `caption_feedback`;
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

--
-- Dumping data for table `caption_feedback`
--

LOCK TABLES `caption_feedback` WRITE;
/*!40000 ALTER TABLE `caption_feedback` DISABLE KEYS */;
/*!40000 ALTER TABLE `caption_feedback` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `caption_styles`
--

DROP TABLE IF EXISTS `caption_styles`;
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

--
-- Dumping data for table `caption_styles`
--

LOCK TABLES `caption_styles` WRITE;
/*!40000 ALTER TABLE `caption_styles` DISABLE KEYS */;
INSERT INTO `caption_styles` VALUES (1,1,'Dynamic mobile','{\"max_words\": 5, \"safe_bottom_percent\": 18, \"highlight_spoken_word\": true}','2026-08-23 18:55:20.018');
/*!40000 ALTER TABLE `caption_styles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `caption_tracks`
--

DROP TABLE IF EXISTS `caption_tracks`;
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

--
-- Dumping data for table `caption_tracks`
--

LOCK TABLES `caption_tracks` WRITE;
/*!40000 ALTER TABLE `caption_tracks` DISABLE KEYS */;
INSERT INTO `caption_tracks` VALUES (1,6,1,'en','Primary captions',1,'auto','auto',0,1),(2,7,1,'en','Primary captions',1,'auto','auto',0,1),(3,8,1,'en','Primary captions',1,'auto','auto',0,1),(4,9,1,'en','Primary captions',1,'auto','auto',0,1),(5,10,1,'en','Primary captions',1,'auto','auto',0,1),(6,18,1,'en','Primary captions',1,'auto','auto',1,0);
/*!40000 ALTER TABLE `caption_tracks` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `clip_candidates`
--

DROP TABLE IF EXISTS `clip_candidates`;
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
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `clip_candidates`
--

LOCK TABLES `clip_candidates` WRITE;
/*!40000 ALTER TABLE `clip_candidates` DISABLE KEYS */;
INSERT INTO `clip_candidates` VALUES (1,1,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 18:56:23.136'),(2,2,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'selected','2026-08-23 19:04:16.957'),(3,3,1,'People are making thousands of dollars each month','People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores I\'ve made millions of dollars with drugs I\'ve been in for more hundreds of thousands of dollars with air I\'ve come to Dallas a date sector from home Our dollars are day from this side hustle',16880,89.634,'proposed','2026-08-23 19:10:28.736'),(4,4,1,'People are making thousands of dollars each month','People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores I\'ve made millions of dollars with drugs I\'ve been in for more hundreds of thousands of dollars with air I\'ve come to Dallas a date sector from home Our dollars are day from this side hustle',16880,89.634,'proposed','2026-08-23 19:15:07.781'),(5,5,1,'The Truth About Passive Income from AI-Generated Shopify Stores','A man discusses the potential of generating passive income through dropshipping products from AI-built Shopify stores, highlighting the ease and potential of this business model. He emphasizes the financial benefits and the scalability of the business, suggesting it could be a viable path for income generation.',15000,89.014,'selected','2026-08-23 19:18:41.341'),(6,6,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'proposed','2026-08-23 15:16:46.660'),(7,7,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'proposed','2026-08-23 15:22:57.405'),(8,8,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 15:23:42.067'),(9,9,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 15:24:21.518'),(10,10,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 15:55:47.492'),(11,11,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 15:56:40.628'),(12,12,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 15:57:11.788'),(13,13,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 15:57:40.543'),(14,14,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'proposed','2026-08-23 17:41:10.099'),(15,15,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'proposed','2026-08-23 17:41:45.366'),(16,16,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 17:43:56.074'),(17,17,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 17:44:25.944'),(18,18,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 17:45:29.618'),(19,19,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'selected','2026-08-23 17:46:02.546'),(20,20,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 17:56:25.654'),(21,21,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 17:56:47.685'),(22,22,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 18:32:11.212'),(23,23,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'proposed','2026-08-23 18:32:17.113'),(24,24,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 18:32:20.026'),(25,25,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 18:32:56.124'),(26,26,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 18:41:14.589'),(27,27,1,'Source video preview','A complete preview of this short source video.',4000,82.371,'proposed','2026-08-23 18:41:18.414'),(28,28,1,'Source video preview','A complete preview of this short source video.',2000,82.229,'proposed','2026-08-23 18:41:19.694');
/*!40000 ALTER TABLE `clip_candidates` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `clip_source_segments`
--

DROP TABLE IF EXISTS `clip_source_segments`;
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
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `clip_source_segments`
--

LOCK TABLES `clip_source_segments` WRITE;
/*!40000 ALTER TABLE `clip_source_segments` DISABLE KEYS */;
INSERT INTO `clip_source_segments` VALUES (1,1,1,1,0,2000,0),(2,2,3,1,0,2000,0),(3,3,5,1,0,16880,0),(4,4,5,1,0,16880,0),(5,5,5,1,0,15000,0),(6,6,17,1,0,4000,0),(7,7,19,1,0,4000,0),(8,8,22,1,0,4000,0),(9,9,26,1,0,4000,0),(10,10,31,1,0,4000,0),(11,11,35,1,0,4000,0),(12,12,39,1,0,4000,0),(13,13,43,1,0,4000,0),(14,14,47,1,0,4000,0),(15,15,52,1,0,4000,0),(16,16,57,1,0,2000,0),(17,17,62,1,0,2000,0),(18,18,66,1,0,4000,0),(19,19,70,1,0,4000,0),(20,20,75,1,0,2000,0),(21,21,80,1,0,2000,0),(22,22,85,1,0,2000,0),(23,23,84,1,0,4000,0),(24,24,85,1,0,2000,0),(25,25,96,1,0,2000,0),(26,26,101,1,0,2000,0),(27,27,100,1,0,4000,0),(28,28,101,1,0,2000,0);
/*!40000 ALTER TABLE `clip_source_segments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `data_consents`
--

DROP TABLE IF EXISTS `data_consents`;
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

--
-- Dumping data for table `data_consents`
--

LOCK TABLES `data_consents` WRITE;
/*!40000 ALTER TABLE `data_consents` DISABLE KEYS */;
/*!40000 ALTER TABLE `data_consents` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `data_provenance`
--

DROP TABLE IF EXISTS `data_provenance`;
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

--
-- Dumping data for table `data_provenance`
--

LOCK TABLES `data_provenance` WRITE;
/*!40000 ALTER TABLE `data_provenance` DISABLE KEYS */;
INSERT INTO `data_provenance` VALUES (1,1,1,NULL,'Improve grounded clip ranking','2027-08-23 14:18:22.609',0,'complete','2026-08-23 14:18:22.609'),(2,2,1,NULL,'Improve grounded clip ranking','2027-08-23 14:58:59.722',0,'complete','2026-08-23 14:58:59.722'),(3,3,1,NULL,'Improve grounded clip ranking','2027-08-23 14:59:00.626',0,'complete','2026-08-23 14:59:00.626'),(4,4,4,NULL,'Improve grounded clip ranking','2027-08-23 15:23:44.117',0,'complete','2026-08-23 15:23:44.117'),(5,6,5,NULL,'Improve grounded clip ranking','2027-08-23 15:24:23.405',0,'complete','2026-08-23 15:24:23.405'),(6,8,6,NULL,'Improve grounded clip ranking','2027-08-23 15:55:48.852',0,'complete','2026-08-23 15:55:48.852'),(7,10,7,NULL,'Improve grounded clip ranking','2027-08-23 15:56:42.200',0,'complete','2026-08-23 15:56:42.200'),(8,12,8,NULL,'Improve grounded clip ranking','2027-08-23 15:57:13.695',0,'complete','2026-08-23 15:57:13.695'),(9,14,9,NULL,'Improve grounded clip ranking','2027-08-23 15:57:42.072',0,'complete','2026-08-23 15:57:42.072'),(10,16,10,NULL,'Improve grounded clip ranking','2027-08-23 17:45:31.617',0,'complete','2026-08-23 17:45:31.617'),(11,18,11,NULL,'Improve grounded clip ranking','2027-08-23 17:46:03.987',0,'complete','2026-08-23 17:46:03.987');
/*!40000 ALTER TABLE `data_provenance` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `dataset_examples`
--

DROP TABLE IF EXISTS `dataset_examples`;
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

--
-- Dumping data for table `dataset_examples`
--

LOCK TABLES `dataset_examples` WRITE;
/*!40000 ALTER TABLE `dataset_examples` DISABLE KEYS */;
/*!40000 ALTER TABLE `dataset_examples` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `datasets`
--

DROP TABLE IF EXISTS `datasets`;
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

--
-- Dumping data for table `datasets`
--

LOCK TABLES `datasets` WRITE;
/*!40000 ALTER TABLE `datasets` DISABLE KEYS */;
/*!40000 ALTER TABLE `datasets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `deletion_requests`
--

DROP TABLE IF EXISTS `deletion_requests`;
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

--
-- Dumping data for table `deletion_requests`
--

LOCK TABLES `deletion_requests` WRITE;
/*!40000 ALTER TABLE `deletion_requests` DISABLE KEYS */;
/*!40000 ALTER TABLE `deletion_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `edit_audio_tracks`
--

DROP TABLE IF EXISTS `edit_audio_tracks`;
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

--
-- Dumping data for table `edit_audio_tracks`
--

LOCK TABLES `edit_audio_tracks` WRITE;
/*!40000 ALTER TABLE `edit_audio_tracks` DISABLE KEYS */;
INSERT INTO `edit_audio_tracks` VALUES (1,8,11,'music',0,0,NULL,18.00,1),(2,9,11,'music',0,0,NULL,18.00,1),(3,10,11,'music',0,0,NULL,18.00,1),(4,11,15,'music',0,0,NULL,35.00,1),(5,15,23,'music',0,0,NULL,25.00,1),(6,17,27,'music',0,0,NULL,25.00,1),(7,18,11,'music',0,0,NULL,18.00,1),(8,20,32,'music',0,0,NULL,25.00,1),(9,22,36,'music',0,0,NULL,25.00,1),(10,24,40,'music',0,0,NULL,25.00,1),(11,26,44,'music',0,0,NULL,25.00,1),(12,32,67,'music',0,0,NULL,25.00,1),(13,34,71,'music',0,0,NULL,25.00,1);
/*!40000 ALTER TABLE `edit_audio_tracks` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `edit_effects`
--

DROP TABLE IF EXISTS `edit_effects`;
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

--
-- Dumping data for table `edit_effects`
--

LOCK TABLES `edit_effects` WRITE;
/*!40000 ALTER TABLE `edit_effects` DISABLE KEYS */;
INSERT INTO `edit_effects` VALUES (1,9,4,499,579,0.88628,'{\"music_analysis_id\": 1, \"beat_no\": 1}','ai'),(2,9,4,4500,4580,0.97243,'{\"music_analysis_id\": 1, \"beat_no\": 9}','ai'),(3,9,4,8501,8581,0.93804,'{\"music_analysis_id\": 1, \"beat_no\": 17}','ai'),(4,9,4,12502,12582,0.85010,'{\"music_analysis_id\": 1, \"beat_no\": 25}','ai'),(5,9,4,14497,14577,0.69978,'{\"music_analysis_id\": 1, \"beat_no\": 29}','ai'),(6,10,4,499,579,0.88628,'{\"music_analysis_id\": 1, \"beat_no\": 1}','ai'),(7,10,4,4500,4580,0.97243,'{\"music_analysis_id\": 1, \"beat_no\": 9}','ai'),(8,10,4,8501,8581,0.93804,'{\"music_analysis_id\": 1, \"beat_no\": 17}','ai'),(9,10,4,12502,12582,0.85010,'{\"music_analysis_id\": 1, \"beat_no\": 25}','ai'),(10,10,4,14497,14577,0.69978,'{\"music_analysis_id\": 1, \"beat_no\": 29}','ai'),(11,11,4,499,579,0.88628,'{\"music_analysis_id\": 2, \"beat_no\": 1}','ai'),(12,15,4,499,579,0.88628,'{\"music_analysis_id\": 3, \"beat_no\": 1}','ai'),(13,17,4,499,579,0.88628,'{\"music_analysis_id\": 4, \"beat_no\": 1}','ai'),(14,18,4,499,579,0.88628,'{\"music_analysis_id\": 1, \"beat_no\": 1}','ai'),(15,18,4,4500,4580,0.97243,'{\"music_analysis_id\": 1, \"beat_no\": 9}','ai'),(16,18,4,8501,8581,0.93804,'{\"music_analysis_id\": 1, \"beat_no\": 17}','ai'),(17,18,4,12502,12582,0.85010,'{\"music_analysis_id\": 1, \"beat_no\": 25}','ai'),(18,18,4,14497,14577,0.69978,'{\"music_analysis_id\": 1, \"beat_no\": 29}','ai'),(19,20,4,499,579,0.88628,'{\"music_analysis_id\": 5, \"beat_no\": 1}','ai'),(20,22,4,499,579,0.88628,'{\"music_analysis_id\": 6, \"beat_no\": 1}','ai'),(21,24,4,499,579,0.88628,'{\"music_analysis_id\": 7, \"beat_no\": 1}','ai'),(22,26,4,499,579,0.88628,'{\"music_analysis_id\": 8, \"beat_no\": 1}','ai'),(23,32,4,499,579,0.88628,'{\"music_analysis_id\": 9, \"beat_no\": 1}','ai'),(24,34,4,499,579,0.88628,'{\"music_analysis_id\": 10, \"beat_no\": 1}','ai');
/*!40000 ALTER TABLE `edit_effects` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `edit_feedback`
--

DROP TABLE IF EXISTS `edit_feedback`;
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

--
-- Dumping data for table `edit_feedback`
--

LOCK TABLES `edit_feedback` WRITE;
/*!40000 ALTER TABLE `edit_feedback` DISABLE KEYS */;
/*!40000 ALTER TABLE `edit_feedback` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `edit_segments`
--

DROP TABLE IF EXISTS `edit_segments`;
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
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `edit_segments`
--

LOCK TABLES `edit_segments` WRITE;
/*!40000 ALTER TABLE `edit_segments` DISABLE KEYS */;
INSERT INTO `edit_segments` VALUES (1,1,1,1,0,2000,0,1.000,1),(2,2,3,1,0,2000,0,1.000,1),(3,3,5,1,0,16880,0,1.000,1),(4,4,5,1,0,16880,0,1.000,1),(5,5,5,1,0,15000,0,1.000,1),(6,6,5,1,0,15000,0,1.000,1),(7,7,5,1,0,15000,0,1.000,1),(8,8,5,1,0,15000,0,1.000,1),(9,9,5,1,0,15000,0,1.000,1),(10,10,5,1,0,15000,0,1.000,1),(11,11,3,1,0,2000,0,1.000,1),(12,12,17,1,0,4000,0,1.000,1),(13,13,19,1,0,4000,0,1.000,1),(14,14,22,1,0,4000,0,1.000,1),(15,15,22,1,0,3000,0,1.000,1),(16,16,26,1,0,4000,0,1.000,1),(17,17,26,1,0,3000,0,1.000,1),(18,18,5,1,0,15000,0,1.000,1),(19,19,31,1,0,4000,0,1.000,1),(20,20,31,1,0,3000,0,1.000,1),(21,21,35,1,0,4000,0,1.000,1),(22,22,35,1,0,3000,0,1.000,1),(23,23,39,1,0,4000,0,1.000,1),(24,24,39,1,0,3000,0,1.000,1),(25,25,43,1,0,4000,0,1.000,1),(26,26,43,1,0,3000,0,1.000,1),(27,27,47,1,0,4000,0,1.000,1),(29,29,57,1,0,2000,0,1.000,1),(30,30,62,1,0,2000,0,1.000,1),(31,31,66,1,0,4000,0,1.000,1),(32,32,66,1,0,3000,0,1.000,1),(33,33,70,1,0,4000,0,1.000,1),(34,34,70,1,0,3000,0,1.000,1),(35,35,75,1,0,2000,0,1.000,1),(36,36,80,1,0,2000,0,1.000,1),(37,37,85,1,0,2000,0,1.000,1),(38,38,84,1,0,4000,0,1.000,1),(39,39,85,1,0,2000,0,1.000,1),(40,40,96,1,0,2000,0,1.000,1),(41,41,101,1,0,2000,0,1.000,1),(42,42,100,1,0,4000,0,1.000,1),(43,43,101,1,0,2000,0,1.000,1);
/*!40000 ALTER TABLE `edit_segments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `edit_versions`
--

DROP TABLE IF EXISTS `edit_versions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edit_versions` (
  `edit_version_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `edit_id` bigint(20) unsigned NOT NULL,
  `parent_edit_version_id` bigint(20) unsigned DEFAULT NULL,
  `version_no` int(10) unsigned NOT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `change_summary` varchar(500) DEFAULT NULL,
  `duration_ms` bigint(20) unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`edit_version_id`),
  UNIQUE KEY `uq_edit_version` (`edit_id`,`version_no`),
  KEY `fk_edit_version_parent` (`parent_edit_version_id`),
  KEY `fk_edit_version_creator` (`created_by_user_id`),
  CONSTRAINT `fk_edit_version_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_edit_version_edit` FOREIGN KEY (`edit_id`) REFERENCES `edits` (`edit_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_edit_version_parent` FOREIGN KEY (`parent_edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`)
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `edit_versions`
--

LOCK TABLES `edit_versions` WRITE;
/*!40000 ALTER TABLE `edit_versions` DISABLE KEYS */;
INSERT INTO `edit_versions` VALUES (1,1,NULL,1,1,'Initial AI preview',2000,'2026-08-23 18:56:23.604'),(2,2,NULL,1,1,'Initial AI preview',2000,'2026-08-23 19:04:17.946'),(3,3,NULL,1,1,'Initial AI preview',16880,'2026-08-23 19:10:35.826'),(4,4,NULL,1,1,'Initial AI preview',16880,'2026-08-23 19:15:13.445'),(5,5,NULL,1,1,'Initial AI preview',15000,'2026-08-23 19:18:45.531'),(6,5,5,2,1,'User editor render',15000,'2026-08-23 13:52:00.882'),(7,5,6,3,1,'User editor render',15000,'2026-08-23 13:58:47.024'),(8,5,7,4,1,'User editor render',15000,'2026-08-23 14:06:02.221'),(9,5,8,5,1,'User editor render',15000,'2026-08-23 14:07:40.146'),(10,5,9,6,1,'User editor render',15000,'2026-08-23 14:14:42.374'),(11,2,2,2,1,'User editor render',2000,'2026-08-23 15:15:21.208'),(12,6,NULL,1,1,'Initial AI preview',4000,'2026-08-23 15:16:48.197'),(13,7,NULL,1,4,'Initial AI preview',4000,'2026-08-23 15:22:58.715'),(14,8,NULL,1,8,'Initial AI preview',4000,'2026-08-23 15:23:43.307'),(15,8,14,2,8,'User editor render',3000,'2026-08-23 15:23:44.598'),(16,9,NULL,1,12,'Initial AI preview',4000,'2026-08-23 15:24:22.563'),(17,9,16,2,12,'User editor render',3000,'2026-08-23 15:24:23.803'),(18,5,10,7,1,'User editor render',15000,'2026-08-23 15:54:50.080'),(19,10,NULL,1,16,'Initial AI preview',4000,'2026-08-23 15:55:48.249'),(20,10,19,2,16,'User editor render',3000,'2026-08-23 15:55:49.479'),(21,11,NULL,1,20,'Initial AI preview',4000,'2026-08-23 15:56:41.532'),(22,11,21,2,20,'User editor render',3000,'2026-08-23 15:56:42.889'),(23,12,NULL,1,24,'Initial AI preview',4000,'2026-08-23 15:57:12.630'),(24,12,23,2,24,'User editor render',3000,'2026-08-23 15:57:14.163'),(25,13,NULL,1,28,'Initial AI preview',4000,'2026-08-23 15:57:41.313'),(26,13,25,2,28,'User editor render',3000,'2026-08-23 15:57:42.516'),(27,14,NULL,1,32,'Initial AI preview',4000,'2026-08-23 17:41:12.186'),(29,16,NULL,1,36,'Initial AI preview',2000,'2026-08-23 17:43:57.113'),(30,17,NULL,1,38,'Initial AI preview',2000,'2026-08-23 17:44:26.815'),(31,18,NULL,1,40,'Initial AI preview',4000,'2026-08-23 17:45:30.640'),(32,18,31,2,40,'User editor render',3000,'2026-08-23 17:45:32.068'),(33,19,NULL,1,44,'Initial AI preview',4000,'2026-08-23 17:46:03.355'),(34,19,33,2,44,'User editor render',3000,'2026-08-23 17:46:04.577'),(35,20,NULL,1,48,'Initial AI preview',2000,'2026-08-23 17:56:26.387'),(36,21,NULL,1,50,'Initial AI preview',2000,'2026-08-23 17:56:48.346'),(37,22,NULL,1,52,'Initial AI preview',2000,'2026-08-23 18:32:12.211'),(38,23,NULL,1,52,'Initial AI preview',4000,'2026-08-23 18:32:18.069'),(39,24,NULL,1,52,'Initial AI preview',2000,'2026-08-23 18:32:21.872'),(40,25,NULL,1,56,'Initial AI preview',2000,'2026-08-23 18:32:56.829'),(41,26,NULL,1,58,'Initial AI preview',2000,'2026-08-23 18:41:15.943'),(42,27,NULL,1,58,'Initial AI preview',4000,'2026-08-23 18:41:19.228'),(43,28,NULL,1,58,'Initial AI preview',2000,'2026-08-23 18:41:20.572');
/*!40000 ALTER TABLE `edit_versions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `edits`
--

DROP TABLE IF EXISTS `edits`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `edits` (
  `edit_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `clip_candidate_id` bigint(20) unsigned DEFAULT NULL,
  `created_by_user_id` bigint(20) unsigned NOT NULL,
  `name` varchar(180) NOT NULL,
  `created_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`edit_id`),
  KEY `fk_edit_project` (`project_id`),
  KEY `fk_edit_candidate` (`clip_candidate_id`),
  KEY `fk_edit_creator` (`created_by_user_id`),
  KEY `ix_edit_video` (`video_id`,`created_at`),
  KEY `fk_edit_video_project` (`video_id`,`project_id`),
  CONSTRAINT `fk_edit_candidate` FOREIGN KEY (`clip_candidate_id`) REFERENCES `clip_candidates` (`clip_candidate_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_edit_creator` FOREIGN KEY (`created_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_edit_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_edit_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `edits`
--

LOCK TABLES `edits` WRITE;
/*!40000 ALTER TABLE `edits` DISABLE KEYS */;
INSERT INTO `edits` VALUES (1,1,1,1,1,'Source video preview','2026-08-23 18:56:23.601'),(2,2,2,2,1,'Source video preview','2026-08-23 19:04:17.938'),(3,3,3,3,1,'People are making thousands of dollars each month','2026-08-23 19:10:35.820'),(4,3,3,4,1,'People are making thousands of dollars each month','2026-08-23 19:15:13.433'),(5,3,3,5,1,'The Truth About Passive Income from AI-Generated Shopify Stores','2026-08-23 19:18:45.524'),(6,4,4,6,1,'Source video preview','2026-08-23 15:16:48.192'),(7,6,5,7,4,'Source video preview','2026-08-23 15:22:58.714'),(8,8,6,8,8,'Source video preview','2026-08-23 15:23:43.304'),(9,10,7,9,12,'Source video preview','2026-08-23 15:24:22.558'),(10,12,8,10,16,'Source video preview','2026-08-23 15:55:48.247'),(11,14,9,11,20,'Source video preview','2026-08-23 15:56:41.530'),(12,16,10,12,24,'Source video preview','2026-08-23 15:57:12.626'),(13,18,11,13,28,'Source video preview','2026-08-23 15:57:41.312'),(14,19,16,14,32,'Source video preview','2026-08-23 17:41:12.182'),(16,25,25,16,36,'Source video preview','2026-08-23 17:43:57.111'),(17,27,29,17,38,'Source video preview','2026-08-23 17:44:26.813'),(18,30,32,18,40,'Source video preview','2026-08-23 17:45:30.637'),(19,32,33,19,44,'Source video preview','2026-08-23 17:46:03.353'),(20,33,35,20,48,'Source video preview','2026-08-23 17:56:26.385'),(21,35,39,21,50,'Source video preview','2026-08-23 17:56:48.345'),(22,37,43,22,52,'Source video preview','2026-08-23 18:32:12.208'),(23,37,42,23,52,'Source video preview','2026-08-23 18:32:18.066'),(24,37,43,24,52,'Source video preview','2026-08-23 18:32:21.870'),(25,42,51,25,56,'Source video preview','2026-08-23 18:32:56.827'),(26,44,55,26,58,'Source video preview','2026-08-23 18:41:15.939'),(27,44,54,27,58,'Source video preview','2026-08-23 18:41:19.227'),(28,44,55,28,58,'Source video preview','2026-08-23 18:41:20.570');
/*!40000 ALTER TABLE `edits` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `effect_types`
--

DROP TABLE IF EXISTS `effect_types`;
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

--
-- Dumping data for table `effect_types`
--

LOCK TABLES `effect_types` WRITE;
/*!40000 ALTER TABLE `effect_types` DISABLE KEYS */;
INSERT INTO `effect_types` VALUES (1,'hard_cut','Hard cut','transition'),(2,'punch_in','Punch in','video'),(3,'crossfade','Crossfade','transition'),(4,'flash_accent','Flash accent','overlay'),(5,'caption_emphasis','Caption emphasis','caption'),(6,'b_roll_swap','B-roll swap','video'),(7,'music_duck','Music duck','audio'),(8,'color_grade','Color grade','video'),(9,'sound_effect','Sound effect','audio');
/*!40000 ALTER TABLE `effect_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `evaluation_runs`
--

DROP TABLE IF EXISTS `evaluation_runs`;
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

--
-- Dumping data for table `evaluation_runs`
--

LOCK TABLES `evaluation_runs` WRITE;
/*!40000 ALTER TABLE `evaluation_runs` DISABLE KEYS */;
/*!40000 ALTER TABLE `evaluation_runs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `feedback_events`
--

DROP TABLE IF EXISTS `feedback_events`;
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

--
-- Dumping data for table `feedback_events`
--

LOCK TABLES `feedback_events` WRITE;
/*!40000 ALTER TABLE `feedback_events` DISABLE KEYS */;
INSERT INTO `feedback_events` VALUES (1,1,3,2,'phase3_test','4c467faa-8168-4507-8f8a-be3c9d69df9c',NULL,'2026-08-23 14:18:22.589','2026-08-23 14:18:22.589'),(2,1,2,2,'candidate_results','10109cc4-bab2-45ad-abc5-c30bd45a34ea',NULL,'2026-08-23 14:58:59.675','2026-08-23 14:58:59.675'),(3,1,2,3,'candidate_results','8be1205d-e9b9-43c2-8098-36e1c9522d26',NULL,'2026-08-23 14:59:00.597','2026-08-23 14:59:00.597'),(4,8,8,2,'api_audit','9c90b626-7222-47e7-b356-7695e4e022f4',NULL,'2026-08-23 15:23:44.100','2026-08-23 15:23:44.100'),(6,12,10,2,'api_audit','5a2ba793-b36d-420f-82d0-732079ac8e89',NULL,'2026-08-23 15:24:23.399','2026-08-23 15:24:23.399'),(8,16,12,2,'api_audit','6e643ff8-8896-4676-b37d-957ff165a0f5',NULL,'2026-08-23 15:55:48.837','2026-08-23 15:55:48.837'),(10,20,14,2,'api_audit','5f80e494-47cf-41f6-8e64-f81fca272161',NULL,'2026-08-23 15:56:42.192','2026-08-23 15:56:42.192'),(12,24,16,2,'api_audit','d766ed97-3018-4a41-aad5-a5db115ddf94',NULL,'2026-08-23 15:57:13.665','2026-08-23 15:57:13.665'),(14,28,18,2,'api_audit','a699dccc-1aa5-4ede-88d8-ff86e62b2366',NULL,'2026-08-23 15:57:42.066','2026-08-23 15:57:42.066'),(16,40,30,2,'api_audit','c0798d90-f90b-45a9-837b-e5e33df56047',NULL,'2026-08-23 17:45:31.607','2026-08-23 17:45:31.607'),(18,44,32,2,'api_audit','26cdbae7-4923-4b22-bccb-aab44e3bcb30',NULL,'2026-08-23 17:46:03.980','2026-08-23 17:46:03.980');
/*!40000 ALTER TABLE `feedback_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `feedback_types`
--

DROP TABLE IF EXISTS `feedback_types`;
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

--
-- Dumping data for table `feedback_types`
--

LOCK TABLES `feedback_types` WRITE;
/*!40000 ALTER TABLE `feedback_types` DISABLE KEYS */;
INSERT INTO `feedback_types` VALUES (1,'candidate_selected','Candidate selected','positive'),(2,'candidate_liked','Candidate liked','positive'),(3,'candidate_disliked','Candidate disliked','negative'),(4,'candidate_rejected','Candidate rejected','negative'),(5,'boundary_changed','Clip boundary changed','mixed'),(6,'hook_changed','Hook changed','mixed'),(7,'caption_corrected','Caption corrected','mixed'),(8,'effect_removed','Effect removed','negative'),(9,'effect_kept','Effect kept','positive'),(10,'exported','Clip exported','positive');
/*!40000 ALTER TABLE `feedback_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `folders`
--

DROP TABLE IF EXISTS `folders`;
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

--
-- Dumping data for table `folders`
--

LOCK TABLES `folders` WRITE;
/*!40000 ALTER TABLE `folders` DISABLE KEYS */;
/*!40000 ALTER TABLE `folders` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `generation_inputs`
--

DROP TABLE IF EXISTS `generation_inputs`;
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

--
-- Dumping data for table `generation_inputs`
--

LOCK TABLES `generation_inputs` WRITE;
/*!40000 ALTER TABLE `generation_inputs` DISABLE KEYS */;
INSERT INTO `generation_inputs` VALUES (1,'YouTube Shorts','Test full local pipeline',NULL,1000,15000,2,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(2,'Instagram Reels','Grow reach',NULL,15000,45000,4,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(3,'YouTube Shorts','Promote the full video',NULL,15000,45000,1,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,'Favor a truthful outcome-oriented hook and a complete standalone payoff.'),(4,'YouTube Shorts','Promote the full video',NULL,15000,45000,1,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,'Favor a truthful outcome-oriented hook and a complete standalone payoff.'),(5,'YouTube Shorts','Promote the full video',NULL,15000,45000,1,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,'Favor a truthful outcome-oriented hook and a complete standalone payoff.'),(6,'YouTube Shorts','Promote the full video',NULL,3000,15000,4,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Audit fixture: favor visual evidence and keep every claim grounded.'),(7,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(8,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(9,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(10,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(11,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(12,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(13,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(14,'All platforms','Grow reach',NULL,15000,45000,1,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(15,'YouTube Shorts','Identity QA',NULL,1000,5000,5,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(16,'YouTube Shorts','Identity QA',NULL,1000,5000,5,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(17,'YouTube Shorts','Identity QA',NULL,1000,5000,5,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(18,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(19,'YouTube Shorts','Promote full video',NULL,1000,5000,2,'fixed','energetic',1,NULL,NULL,NULL,1,1,1,'Use only visible evidence.'),(20,'YouTube Shorts','Identity QA',NULL,1000,5000,5,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(21,'YouTube Shorts','Identity QA',NULL,1000,5000,5,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(22,'YouTube Shorts','Snapshot B objective',NULL,15000,45000,3,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(23,'YouTube Shorts','Changed after snapshot',NULL,15000,45000,3,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(24,'YouTube Shorts','Snapshot B objective',NULL,15000,45000,3,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(25,'YouTube Shorts','Identity QA',NULL,1000,5000,5,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(26,'YouTube Shorts','Snapshot B objective',NULL,15000,45000,3,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(27,'YouTube Shorts','Changed after snapshot',NULL,15000,45000,3,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL),(28,'YouTube Shorts','Snapshot B objective',NULL,15000,45000,3,'fixed','balanced',1,NULL,NULL,NULL,1,1,1,NULL);
/*!40000 ALTER TABLE `generation_inputs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `generation_runs`
--

DROP TABLE IF EXISTS `generation_runs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `generation_runs` (
  `generation_run_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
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
  CONSTRAINT `fk_generation_job` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_generation_model` FOREIGN KEY (`ai_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_generation_policy` FOREIGN KEY (`policy_version_id`) REFERENCES `policy_versions` (`policy_version_id`),
  CONSTRAINT `fk_generation_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_generation_ranker` FOREIGN KEY (`ranking_model_version_id`) REFERENCES `ai_model_versions` (`ai_model_version_id`),
  CONSTRAINT `fk_generation_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_generation_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=29 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `generation_runs`
--

LOCK TABLES `generation_runs` WRITE;
/*!40000 ALTER TABLE `generation_runs` DISABLE KEYS */;
INSERT INTO `generation_runs` VALUES (1,1,1,2,1,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:55:59.269','2026-08-23 12:56:23.623'),(2,2,2,3,1,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 19:04:10.295','2026-08-23 13:04:18.008'),(3,3,3,4,1,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 19:07:14.801','2026-08-23 13:10:35.873'),(4,3,3,5,1,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 19:14:07.477','2026-08-23 13:15:13.543'),(5,3,3,6,1,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 19:18:18.285','2026-08-23 13:18:45.605'),(6,4,4,13,1,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:16:37.876','2026-08-23 15:16:48.239'),(7,6,5,14,4,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:22:55.721','2026-08-23 15:22:58.732'),(8,8,6,15,8,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:23:39.987','2026-08-23 15:23:43.327'),(9,10,7,17,12,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:24:20.076','2026-08-23 15:24:22.603'),(10,12,8,20,16,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:55:42.598','2026-08-23 15:55:48.261'),(11,14,9,22,20,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:56:35.969','2026-08-23 15:56:41.549'),(12,16,10,24,24,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:57:06.597','2026-08-23 15:57:12.674'),(13,18,11,26,28,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 15:57:36.515','2026-08-23 15:57:41.333'),(14,19,16,28,32,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 17:40:58.048','2026-08-23 17:41:12.238'),(15,23,21,29,34,2,3,1,'simple','candidate-v1','failed','2026-08-23 17:41:41.851','2026-08-23 17:41:46.344'),(16,25,25,30,36,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 17:43:48.693','2026-08-23 17:43:57.131'),(17,27,29,31,38,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 17:44:21.355','2026-08-23 17:44:26.829'),(18,30,32,32,40,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 17:45:24.755','2026-08-23 17:45:30.674'),(19,32,33,34,44,2,3,1,'advanced','candidate-v1','succeeded','2026-08-23 17:45:58.507','2026-08-23 17:46:03.372'),(20,33,35,36,48,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 17:56:21.143','2026-08-23 17:56:26.401'),(21,35,39,37,50,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 17:56:44.289','2026-08-23 17:56:48.360'),(22,37,43,38,52,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:26:52.226','2026-08-23 18:32:12.230'),(23,37,42,39,52,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:26:52.753','2026-08-23 18:32:18.094'),(24,37,43,40,52,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:26:52.801','2026-08-23 18:32:21.892'),(25,42,51,41,56,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:32:52.436','2026-08-23 18:32:56.842'),(26,44,55,42,58,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:33:03.804','2026-08-23 18:41:16.009'),(27,44,54,43,58,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:33:04.135','2026-08-23 18:41:19.237'),(28,44,55,44,58,2,3,1,'simple','candidate-v1','succeeded','2026-08-23 18:33:04.140','2026-08-23 18:41:20.589');
/*!40000 ALTER TABLE `generation_runs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `generation_setting_snapshots`
--

DROP TABLE IF EXISTS `generation_setting_snapshots`;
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

--
-- Dumping data for table `generation_setting_snapshots`
--

LOCK TABLES `generation_setting_snapshots` WRITE;
/*!40000 ALTER TABLE `generation_setting_snapshots` DISABLE KEYS */;
INSERT INTO `generation_setting_snapshots` VALUES (1,'project-settings.v1',1,'YouTube Shorts','request','Test full local pipeline','request',1000,'request',15000,'request','balanced','request','2026-08-24 00:21:05.724'),(2,'project-settings.v1',1,'Instagram Reels','request','Grow reach','request',15000,'request',45000,'request','balanced','request','2026-08-24 00:21:05.724'),(3,'project-settings.v1',1,'YouTube Shorts','request','Promote the full video','request',15000,'request',45000,'request','balanced','request','2026-08-24 00:21:05.724'),(4,'project-settings.v1',1,'YouTube Shorts','request','Promote the full video','request',15000,'request',45000,'request','balanced','request','2026-08-24 00:21:05.724'),(5,'project-settings.v1',1,'YouTube Shorts','request','Promote the full video','request',15000,'request',45000,'request','balanced','request','2026-08-24 00:21:05.724'),(6,'project-settings.v1',1,'YouTube Shorts','request','Promote the full video','request',3000,'request',15000,'request','energetic','request','2026-08-24 00:21:05.724'),(7,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(8,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(9,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(10,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(11,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(12,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(13,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(14,'project-settings.v1',1,'All platforms','request','Grow reach','request',15000,'request',45000,'request','balanced','request','2026-08-24 00:21:05.724'),(15,'project-settings.v1',1,'YouTube Shorts','request','Identity QA','request',1000,'request',5000,'request','balanced','request','2026-08-24 00:21:05.724'),(16,'project-settings.v1',1,'YouTube Shorts','request','Identity QA','request',1000,'request',5000,'request','balanced','request','2026-08-24 00:21:05.724'),(17,'project-settings.v1',1,'YouTube Shorts','request','Identity QA','request',1000,'request',5000,'request','balanced','request','2026-08-24 00:21:05.724'),(18,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(19,'project-settings.v1',1,'YouTube Shorts','request','Promote full video','request',1000,'request',5000,'request','energetic','request','2026-08-24 00:21:05.724'),(20,'project-settings.v1',1,'YouTube Shorts','request','Identity QA','request',1000,'request',5000,'request','balanced','request','2026-08-24 00:21:05.724'),(21,'project-settings.v1',1,'YouTube Shorts','request','Identity QA','request',1000,'request',5000,'request','balanced','request','2026-08-24 00:21:05.724'),(22,'project-settings.v1',3,'YouTube Shorts','project','Snapshot B objective','video',15000,'project',45000,'project','balanced','project','2026-08-23 18:26:52.230'),(23,'project-settings.v1',4,'YouTube Shorts','project','Changed after snapshot','project',15000,'project',45000,'project','balanced','project','2026-08-23 18:26:52.754'),(24,'project-settings.v1',4,'YouTube Shorts','project','Snapshot B objective','video',15000,'project',45000,'project','balanced','project','2026-08-23 18:26:52.801'),(25,'project-settings.v1',1,'YouTube Shorts','request','Identity QA','request',1000,'request',5000,'request','balanced','project','2026-08-23 18:32:52.439'),(26,'project-settings.v1',3,'YouTube Shorts','project','Snapshot B objective','video',15000,'project',45000,'project','balanced','project','2026-08-23 18:33:03.807'),(27,'project-settings.v1',4,'YouTube Shorts','project','Changed after snapshot','project',15000,'project',45000,'project','balanced','project','2026-08-23 18:33:04.135'),(28,'project-settings.v1',4,'YouTube Shorts','project','Snapshot B objective','video',15000,'project',45000,'project','balanced','project','2026-08-23 18:33:04.140');
/*!40000 ALTER TABLE `generation_setting_snapshots` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `hook_families`
--

DROP TABLE IF EXISTS `hook_families`;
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

--
-- Dumping data for table `hook_families`
--

LOCK TABLES `hook_families` WRITE;
/*!40000 ALTER TABLE `hook_families` DISABLE KEYS */;
/*!40000 ALTER TABLE `hook_families` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_statuses`
--

DROP TABLE IF EXISTS `job_statuses`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_statuses` (
  `job_status_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `status_key` varchar(32) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  `is_terminal` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`job_status_id`),
  UNIQUE KEY `status_key` (`status_key`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_statuses`
--

LOCK TABLES `job_statuses` WRITE;
/*!40000 ALTER TABLE `job_statuses` DISABLE KEYS */;
INSERT INTO `job_statuses` VALUES (1,'queued','Queued',0),(2,'running','Running',0),(3,'succeeded','Succeeded',1),(4,'failed','Failed',1),(5,'cancelled','Cancelled',1);
/*!40000 ALTER TABLE `job_statuses` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_types`
--

DROP TABLE IF EXISTS `job_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `job_types` (
  `job_type_id` smallint(5) unsigned NOT NULL AUTO_INCREMENT,
  `type_key` varchar(48) NOT NULL,
  `display_name` varchar(80) NOT NULL,
  PRIMARY KEY (`job_type_id`),
  UNIQUE KEY `type_key` (`type_key`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_types`
--

LOCK TABLES `job_types` WRITE;
/*!40000 ALTER TABLE `job_types` DISABLE KEYS */;
INSERT INTO `job_types` VALUES (1,'ingest','Ingest media'),(2,'transcribe','Transcribe'),(3,'analyze','Analyze'),(4,'generate','Generate clips'),(5,'render','Render'),(6,'publish','Publish'),(7,'collect_metrics','Collect metrics');
/*!40000 ALTER TABLE `job_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `media_assets`
--

DROP TABLE IF EXISTS `media_assets`;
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
) ENGINE=InnoDB AUTO_INCREMENT=107 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `media_assets`
--

LOCK TABLES `media_assets` WRITE;
/*!40000 ALTER TABLE `media_assets` DISABLE KEYS */;
INSERT INTO `media_assets` VALUES (1,1,1,1,'upload-test.mp4','uploads/2026/08/cc151f7934b7b5b5f811bc759f46641f275b64bb.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 18:55:38.139',NULL),(2,1,7,1,'candidate-1-preview.mp4','outputs/project-1/candidate-1-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 18:56:23.612',NULL),(3,1,1,1,'upload-test.mp4','uploads/2026/08/329cf993e225a4d155aa00a9eb3b39a3ac5065eb.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 19:04:10.237',NULL),(4,1,7,1,'candidate-2-preview.mp4','outputs/project-2/candidate-2-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 19:04:17.977',NULL),(5,1,1,1,'video1.mp4','uploads/2026/08/736e8044d69aa2463de47ebd44945a0ad7b817c7.mp4','video/mp4',154451713,'a39c4838f40f2a4103e5d0f14666670e6b93f85b2aab2079768427bacab6f9f8',1176346,1920,1080,'2026-08-23 19:07:08.742',NULL),(6,1,7,1,'candidate-3-preview.mp4','outputs/project-3/candidate-3-preview.mp4','video/mp4',2866805,'bfd01658bd17f4b3fab81c09c14b6c2caa4efe19a2130de41b2f9e55f27dd9f0',16880,720,1280,'2026-08-23 19:10:35.849',NULL),(7,1,7,1,'candidate-4-preview.mp4','outputs/project-3/candidate-4-preview.mp4','video/mp4',2866805,'bfd01658bd17f4b3fab81c09c14b6c2caa4efe19a2130de41b2f9e55f27dd9f0',16880,720,1280,'2026-08-23 19:15:13.490',NULL),(8,1,7,1,'candidate-5-preview.mp4','outputs/project-3/candidate-5-preview.mp4','video/mp4',2510333,'af81514cc09a7df967feb5ff32b8129e6c1dd843643c0c61466814cfd7225362',15000,720,1280,'2026-08-23 19:18:45.568',NULL),(9,1,7,1,'edit-version-6.mp4','outputs/project-3/edit-version-6.mp4','video/mp4',2542333,'0679e694b6c9a868dc5c170d86f265e08f525eded9939c12e91ea9a5e4427d80',15000,720,1280,'2026-08-23 13:52:34.783',NULL),(10,1,7,1,'edit-version-7.mp4','outputs/project-3/edit-version-7.mp4','video/mp4',2558472,'38a39b8eb6137f7381ba4076be6cd90be7b5dda8545e1c236b5f8ec4cade4819',15000,720,1280,'2026-08-23 13:58:57.514',NULL),(11,1,2,1,'120bpm-click.wav','music/2026/08/6af01d029ffc26afe382c99844294b23d7ca3c3e.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 14:05:51.618',NULL),(12,1,7,1,'edit-version-8.mp4','outputs/project-3/edit-version-8.mp4','video/mp4',2542333,'0679e694b6c9a868dc5c170d86f265e08f525eded9939c12e91ea9a5e4427d80',15000,720,1280,'2026-08-23 14:06:08.980',NULL),(13,1,7,1,'edit-version-9.mp4','outputs/project-3/edit-version-9.mp4','video/mp4',2494898,'49ee71d624bab9287e847fd679128c5fc2af6393ce760af0f3a81069d57fdb56',15000,720,1280,'2026-08-23 14:07:46.492',NULL),(14,1,7,1,'edit-version-10.mp4','outputs/project-3/edit-version-10.mp4','video/mp4',2502656,'b1fb3dedbbdf11a115e66a2a4b7d3a9bc9739a57aa84ff6a20f0c8dc0aa35469',15000,720,1280,'2026-08-23 14:14:58.743',NULL),(15,1,2,1,'120bpm-click.wav','music/2026/08/76ce438b568a376abd17264d2e3dfa629e6447a8.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:14:58.486',NULL),(16,1,7,1,'edit-version-11.mp4','outputs/project-2/edit-version-11.mp4','video/mp4',23504,'15e7c93fe3748cdae74280c8bfab4d18ecd37751007bfde4e1d8d75f9f068e9d',2000,720,1280,'2026-08-23 15:15:25.300',NULL),(17,1,1,1,'scene-silence.mp4','uploads/2026/08/cb87c9ab4884d931e96dcdee7f19026ad4e437c3.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:16:37.841',NULL),(18,1,7,1,'candidate-6-preview.mp4','outputs/project-4/candidate-6-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:16:48.221',NULL),(19,4,1,4,'scene-silence.mp4','uploads/2026/08/d2e964997d5569d487d7ec6d8dc939ef5302038f.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:22:55.485',NULL),(20,4,2,4,'120bpm-click.wav','music/2026/08/14a3564247995f046070e09d689790d89672be77.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:22:55.643',NULL),(21,4,7,4,'candidate-7-preview.mp4','outputs/project-6/candidate-7-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:22:58.723',NULL),(22,7,1,8,'scene-silence.mp4','uploads/2026/08/376c48fe5f5833958e059d9d7d4272e275b30d0e.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:23:39.782',NULL),(23,7,2,8,'120bpm-click.wav','music/2026/08/cb362dacd8cd5cc266c7b727ab05b31f09e5f370.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:23:39.915',NULL),(24,7,7,8,'candidate-8-preview.mp4','outputs/project-8/candidate-8-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:23:43.312',NULL),(25,7,7,8,'edit-version-15.mp4','outputs/project-8/edit-version-15.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 15:23:46.356',NULL),(26,10,1,12,'scene-silence.mp4','uploads/2026/08/4d0de935b12a9a6115273645778209cd8b87311f.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:24:19.812',NULL),(27,10,2,12,'120bpm-click.wav','music/2026/08/facdf473fb98ae4d5d10d0ba43d9a29c4ef010c8.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:24:19.993',NULL),(28,10,7,12,'candidate-9-preview.mp4','outputs/project-10/candidate-9-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:24:22.582',NULL),(29,10,7,12,'edit-version-17.mp4','outputs/project-10/edit-version-17.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 15:24:25.507',NULL),(30,1,7,1,'edit-version-18.mp4','outputs/project-3/edit-version-18.mp4','video/mp4',2458608,'c41e9deffff245d1ce5e3b92e6b0d9fa0b461f4c85a8c625e2feda723880becd',15000,720,1280,'2026-08-23 15:55:05.351',NULL),(31,13,1,16,'scene-silence.mp4','uploads/2026/08/24f1f63d764cc798bdb4ff450fd7cc98d2a5f894.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:55:42.368',NULL),(32,13,2,16,'120bpm-click.wav','music/2026/08/a0b0df0ae838415110382e1ba6311c131f93f5ca.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:55:42.527',NULL),(33,13,7,16,'candidate-10-preview.mp4','outputs/project-12/candidate-10-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:55:48.254',NULL),(34,13,7,16,'edit-version-20.mp4','outputs/project-12/edit-version-20.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 15:55:51.024',NULL),(35,16,1,20,'scene-silence.mp4','uploads/2026/08/030b934fb348d9c47a59ab1d6b13c9fa23e44f10.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:56:35.756',NULL),(36,16,2,20,'120bpm-click.wav','music/2026/08/dbb7c3619427e9bdb167900f0c1591fe41e01075.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:56:35.915',NULL),(37,16,7,20,'candidate-11-preview.mp4','outputs/project-14/candidate-11-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:56:41.537',NULL),(38,16,7,20,'edit-version-22.mp4','outputs/project-14/edit-version-22.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 15:56:44.311',NULL),(39,19,1,24,'scene-silence.mp4','uploads/2026/08/77fa6d1074141a04bd815f71219028fde19fd6e4.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:57:06.384',NULL),(40,19,2,24,'120bpm-click.wav','music/2026/08/0b3ac1c053b27b8ee97ee27fd81f86a0b9043075.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:57:06.524',NULL),(41,19,7,24,'candidate-12-preview.mp4','outputs/project-16/candidate-12-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:57:12.639',NULL),(42,19,7,24,'edit-version-24.mp4','outputs/project-16/edit-version-24.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 15:57:15.487',NULL),(43,22,1,28,'scene-silence.mp4','uploads/2026/08/cd4875a3cddb6ffffcd7abbd98e3d3ef2f702482.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 15:57:36.260',NULL),(44,22,2,28,'120bpm-click.wav','music/2026/08/e12eacbb2805cfafdf64ebdb981595dabb427286.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 15:57:36.420',NULL),(45,22,7,28,'candidate-13-preview.mp4','outputs/project-18/candidate-13-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 15:57:41.318',NULL),(46,22,7,28,'edit-version-26.mp4','outputs/project-18/edit-version-26.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 15:57:44.198',NULL),(47,25,1,32,'scene-silence.mp4','uploads/2026/08/3b1a2ef91cd5fffc4c617d4f855a0064eaa3e83d.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:40:56.840',NULL),(48,25,1,32,'upload-test.mp4','uploads/2026/08/12ea6f7b2389c858fe09a2b6ebc258f4dcbb0c17.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 17:40:57.119',NULL),(49,25,1,32,'shopify-first-15s.mp4','uploads/2026/08/173ec5a28fd1e33506a880e3a87a6fd533ad7829.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 17:40:57.559',NULL),(50,25,7,32,'candidate-14-preview.mp4','outputs/project-19/video-16/candidate-14-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 17:41:12.203',NULL),(51,25,1,32,'scene-silence.mp4','uploads/2026/08/cf7b482164a16e62ab33a9d08e76d7729bbd5e62.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:41:13.466',NULL),(52,27,1,34,'scene-silence.mp4','uploads/2026/08/bb5c228d3fba91cfdc4bb659f21b6a37cbf64578.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:41:41.283',NULL),(53,27,1,34,'upload-test.mp4','uploads/2026/08/929c83dfdb61c5dd2327cb68c8bbd8c807490cf7.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 17:41:41.378',NULL),(54,27,1,34,'shopify-first-15s.mp4','uploads/2026/08/1c40132d5640cf34f646698c39b0269009440e14.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 17:41:41.582',NULL),(55,27,1,34,'scene-silence.mp4','uploads/2026/08/911276fb8756326888e250ca08a3b73b6bb62bd9.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:41:42.904',NULL),(56,29,1,36,'scene-silence.mp4','uploads/2026/08/07d07708c558b72a00490460161bebb74c50d521.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:43:47.571',NULL),(57,29,1,36,'upload-test.mp4','uploads/2026/08/70e96ca33663d0f7a9a9ffa91591cdbdbe3443b3.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 17:43:47.743',NULL),(58,29,1,36,'shopify-first-15s.mp4','uploads/2026/08/f0a28b3b08cc889646a1aa678e604c6d1d6d3d1e.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 17:43:48.106',NULL),(59,29,7,36,'candidate-16-preview.mp4','outputs/project-25/video-25/candidate-16-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 17:43:57.123',NULL),(60,29,1,36,'scene-silence.mp4','uploads/2026/08/39f8be7564ca2cd0348b24befdb5c8e60f2e8b27.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:43:57.571',NULL),(61,31,1,38,'scene-silence.mp4','uploads/2026/08/7ad305d7b1bcaf06a2e885d8e9a19ce6ff0ed900.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:44:20.836',NULL),(62,31,1,38,'upload-test.mp4','uploads/2026/08/0f1b962b3bfbc2188ef570e979db2d957d3b6847.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 17:44:20.932',NULL),(63,31,1,38,'shopify-first-15s.mp4','uploads/2026/08/5c1942d51de1728c82c607593429e464201e504e.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 17:44:21.111',NULL),(64,31,7,38,'candidate-17-preview.mp4','outputs/project-27/video-29/candidate-17-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 17:44:26.821',NULL),(65,31,1,38,'scene-silence.mp4','uploads/2026/08/580c38d202c6a93805ca25de3836dfdf48ce76ff.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:44:27.303',NULL),(66,33,1,40,'scene-silence.mp4','uploads/2026/08/0e4c7d50875027f63c9061ccb95a10486765e05f.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:45:24.466',NULL),(67,33,2,40,'120bpm-click.wav','music/2026/08/60bd27f4c7bfd7fec19a7d66499fc4ed53827fc0.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 17:45:24.648',NULL),(68,33,7,40,'candidate-18-preview.mp4','outputs/project-30/video-32/candidate-18-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 17:45:30.656',NULL),(69,33,7,40,'edit-version-32.mp4','outputs/project-30/video-32/edit-version-32.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 17:45:33.526',NULL),(70,36,1,44,'scene-silence.mp4','uploads/2026/08/60619f56b680bdf3a587afec52649b879f2b726e.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:45:58.280',NULL),(71,36,2,44,'120bpm-click.wav','music/2026/08/b814236678e29359736ad5eac64f82c249a07379.wav','audio/x-wav',661578,'cd1261969027b923da0e862be0218adaae37b29cdca9056d5ebd41880420bf91',15000,NULL,NULL,'2026-08-23 17:45:58.450',NULL),(72,36,7,44,'candidate-19-preview.mp4','outputs/project-32/video-33/candidate-19-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 17:46:03.362',NULL),(73,36,7,44,'edit-version-34.mp4','outputs/project-32/video-33/edit-version-34.mp4','video/mp4',32229,'5473ace754acf68a089a11f36c70be71e7e18dcc442c535ebf48dfa64f73e3ba',3000,720,1280,'2026-08-23 17:46:06.256',NULL),(74,39,1,48,'scene-silence.mp4','uploads/2026/08/8189dc1ff4ac77096943a792dd12d3bf67eed5cd.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:56:20.498',NULL),(75,39,1,48,'upload-test.mp4','uploads/2026/08/69b9f289b86fb001881e8ad139ddf27bb6105da9.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 17:56:20.635',NULL),(76,39,1,48,'shopify-first-15s.mp4','uploads/2026/08/f15b58dd9ee40bf26d873ffe02a5801342b1ebf6.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 17:56:20.874',NULL),(77,39,7,48,'candidate-20-preview.mp4','outputs/project-33/video-35/candidate-20-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 17:56:26.394',NULL),(78,39,1,48,'scene-silence.mp4','uploads/2026/08/6742bae1b599c4e911dcb91dddb54f44b257f67f.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:56:27.349',NULL),(79,41,1,50,'scene-silence.mp4','uploads/2026/08/5207983b48440e28422a808440c1dbca7633ef16.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:56:43.733',NULL),(80,41,1,50,'upload-test.mp4','uploads/2026/08/94aa3cd2661fdef35883ded9bc83e66f4d25ed1d.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 17:56:43.884',NULL),(81,41,1,50,'shopify-first-15s.mp4','uploads/2026/08/31b35a331f8fb6adff249b9547f430f4d31046f0.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 17:56:44.072',NULL),(82,41,7,50,'candidate-21-preview.mp4','outputs/project-35/video-39/candidate-21-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 17:56:48.352',NULL),(83,41,1,50,'scene-silence.mp4','uploads/2026/08/085c23ec20243f400349570330eca842066a4068.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 17:56:48.930',NULL),(84,43,1,52,'scene-silence.mp4','uploads/2026/08/c293c7cbb12c8cc2416c8c7b8ff4f24a6ee0c474.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:26:51.570',NULL),(85,43,1,52,'upload-test.mp4','uploads/2026/08/8de50e111f6842262932fe946ce64734efb074c6.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 18:26:51.696',NULL),(86,43,1,52,'shopify-first-15s.mp4','uploads/2026/08/1038eb550bb54bef98b25242369fefe2bd399936.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 18:26:51.873',NULL),(87,43,1,52,'scene-silence.mp4','uploads/2026/08/0a619b73439a0546ed21b0906d166e87bf331e67.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:26:52.990',NULL),(88,45,1,54,'scene-silence.mp4','uploads/2026/08/07d69a95b59fea2e7304dbc4ddb658f54c326061.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:29:30.410',NULL),(89,46,1,55,'scene-silence-a.mp4','uploads/2026/08/3a345711bf84047b5425328011193d52a973de25.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:29:56.390',NULL),(90,46,1,55,'upload-test.mp4','uploads/2026/08/574f3f68920ead1bc20dca7ae98e4f6cc731c022.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 18:29:56.641',NULL),(91,46,1,55,'shopify-first-15s.mp4','uploads/2026/08/0a190590e1cd3482d8b0d52560199e8a4b31fc43.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 18:29:56.855',NULL),(92,43,7,52,'candidate-22-preview.mp4','outputs/project-37/video-43/candidate-22-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 18:32:12.221',NULL),(93,43,7,52,'candidate-23-preview.mp4','outputs/project-37/video-42/candidate-23-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 18:32:18.080',NULL),(94,43,7,52,'candidate-24-preview.mp4','outputs/project-37/video-43/candidate-24-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 18:32:21.884',NULL),(95,47,1,56,'scene-silence.mp4','uploads/2026/08/8f71d2e47181e4f53f37cc4892781d1bbe9fdd71.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:32:51.827',NULL),(96,47,1,56,'upload-test.mp4','uploads/2026/08/fc8c2c98dd52728153372efdeb189fa31053cd78.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 18:32:51.944',NULL),(97,47,1,56,'shopify-first-15s.mp4','uploads/2026/08/1536811babe1d9fcadcc10a5aaf40cde5f8a3495.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 18:32:52.177',NULL),(98,47,7,56,'candidate-25-preview.mp4','outputs/project-42/video-51/candidate-25-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 18:32:56.836',NULL),(99,47,1,56,'scene-silence.mp4','uploads/2026/08/e1a97ac7c57a1cc87d91877dca138447061c5b49.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:32:57.289',NULL),(100,49,1,58,'scene-silence.mp4','uploads/2026/08/48867ecf5524f1a6e70b0178b4e136f0ee0d5379.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:33:03.201',NULL),(101,49,1,58,'upload-test.mp4','uploads/2026/08/4d48439c9428f655234d9f35b776a93e0c4c5655.mp4','video/mp4',22554,'cabc7c31d15838b016832aa20e896bde825169c149ea72531956a73c16096478',2000,360,640,'2026-08-23 18:33:03.332',NULL),(102,49,1,58,'shopify-first-15s.mp4','uploads/2026/08/af5c582bd7a1bf72794c4c76cfd28bf6e5efeef0.mp4','video/mp4',8979169,'27de9b4f3b4f0dbf76f397a2f160262a76c926c26c29464842ba7da2b79b5708',15000,1920,1080,'2026-08-23 18:33:03.515',NULL),(103,49,1,58,'scene-silence.mp4','uploads/2026/08/ec78ba4935d8d4fb643cb3e822f8dd53a867e841.mp4','video/mp4',36722,'a4d751be823d78a435d36b6f8c8efd7cd28325267b94a11f0cedf4fb481acbf7',4000,320,180,'2026-08-23 18:33:04.278',NULL),(104,49,7,58,'candidate-26-preview.mp4','outputs/project-44/video-55/candidate-26-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 18:41:15.984',NULL),(105,49,7,58,'candidate-27-preview.mp4','outputs/project-44/video-54/candidate-27-preview.mp4','video/mp4',38868,'e17c32318ce7868b0825427f6e19726debd19cc8440f11aaae81d26529b5c9bd',4000,720,1280,'2026-08-23 18:41:19.231',NULL),(106,49,7,58,'candidate-28-preview.mp4','outputs/project-44/video-55/candidate-28-preview.mp4','video/mp4',35672,'daab484547ade83fc78c5972ffcafe0d9374079bae95df602392c5bbe3cb2f58',2000,720,1280,'2026-08-23 18:41:20.579',NULL);
/*!40000 ALTER TABLE `media_assets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `media_streams`
--

DROP TABLE IF EXISTS `media_streams`;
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
) ENGINE=InnoDB AUTO_INCREMENT=118 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `media_streams`
--

LOCK TABLES `media_streams` WRITE;
/*!40000 ALTER TABLE `media_streams` DISABLE KEYS */;
INSERT INTO `media_streams` VALUES (1,1,0,'video','h264',NULL,NULL,NULL),(2,1,1,'audio','aac',NULL,44100,1),(3,3,0,'video','h264',NULL,NULL,NULL),(4,3,1,'audio','aac',NULL,44100,1),(5,5,0,'video','h264',NULL,NULL,NULL),(6,5,1,'audio','aac',NULL,44100,2),(7,11,0,'audio','pcm_s16le',NULL,22050,1),(8,15,0,'audio','pcm_s16le',NULL,22050,1),(9,17,0,'video','h264',NULL,NULL,NULL),(10,17,1,'audio','aac',NULL,22050,1),(11,19,0,'video','h264',NULL,NULL,NULL),(12,19,1,'audio','aac',NULL,22050,1),(13,20,0,'audio','pcm_s16le',NULL,22050,1),(14,22,0,'video','h264',NULL,NULL,NULL),(15,22,1,'audio','aac',NULL,22050,1),(16,23,0,'audio','pcm_s16le',NULL,22050,1),(17,26,0,'video','h264',NULL,NULL,NULL),(18,26,1,'audio','aac',NULL,22050,1),(19,27,0,'audio','pcm_s16le',NULL,22050,1),(20,31,0,'video','h264',NULL,NULL,NULL),(21,31,1,'audio','aac',NULL,22050,1),(22,32,0,'audio','pcm_s16le',NULL,22050,1),(23,35,0,'video','h264',NULL,NULL,NULL),(24,35,1,'audio','aac',NULL,22050,1),(25,36,0,'audio','pcm_s16le',NULL,22050,1),(26,39,0,'video','h264',NULL,NULL,NULL),(27,39,1,'audio','aac',NULL,22050,1),(28,40,0,'audio','pcm_s16le',NULL,22050,1),(29,43,0,'video','h264',NULL,NULL,NULL),(30,43,1,'audio','aac',NULL,22050,1),(31,44,0,'audio','pcm_s16le',NULL,22050,1),(32,47,0,'video','h264',NULL,NULL,NULL),(33,47,1,'audio','aac',NULL,22050,1),(34,48,0,'video','h264',NULL,NULL,NULL),(35,48,1,'audio','aac',NULL,44100,1),(36,49,0,'video','h264',NULL,NULL,NULL),(37,49,1,'audio','aac',NULL,44100,2),(38,51,0,'video','h264',NULL,NULL,NULL),(39,51,1,'audio','aac',NULL,22050,1),(40,52,0,'video','h264',NULL,NULL,NULL),(41,52,1,'audio','aac',NULL,22050,1),(42,53,0,'video','h264',NULL,NULL,NULL),(43,53,1,'audio','aac',NULL,44100,1),(44,54,0,'video','h264',NULL,NULL,NULL),(45,54,1,'audio','aac',NULL,44100,2),(46,55,0,'video','h264',NULL,NULL,NULL),(47,55,1,'audio','aac',NULL,22050,1),(48,56,0,'video','h264',NULL,NULL,NULL),(49,56,1,'audio','aac',NULL,22050,1),(50,57,0,'video','h264',NULL,NULL,NULL),(51,57,1,'audio','aac',NULL,44100,1),(52,58,0,'video','h264',NULL,NULL,NULL),(53,58,1,'audio','aac',NULL,44100,2),(54,60,0,'video','h264',NULL,NULL,NULL),(55,60,1,'audio','aac',NULL,22050,1),(56,61,0,'video','h264',NULL,NULL,NULL),(57,61,1,'audio','aac',NULL,22050,1),(58,62,0,'video','h264',NULL,NULL,NULL),(59,62,1,'audio','aac',NULL,44100,1),(60,63,0,'video','h264',NULL,NULL,NULL),(61,63,1,'audio','aac',NULL,44100,2),(62,65,0,'video','h264',NULL,NULL,NULL),(63,65,1,'audio','aac',NULL,22050,1),(64,66,0,'video','h264',NULL,NULL,NULL),(65,66,1,'audio','aac',NULL,22050,1),(66,67,0,'audio','pcm_s16le',NULL,22050,1),(67,70,0,'video','h264',NULL,NULL,NULL),(68,70,1,'audio','aac',NULL,22050,1),(69,71,0,'audio','pcm_s16le',NULL,22050,1),(70,74,0,'video','h264',NULL,NULL,NULL),(71,74,1,'audio','aac',NULL,22050,1),(72,75,0,'video','h264',NULL,NULL,NULL),(73,75,1,'audio','aac',NULL,44100,1),(74,76,0,'video','h264',NULL,NULL,NULL),(75,76,1,'audio','aac',NULL,44100,2),(76,78,0,'video','h264',NULL,NULL,NULL),(77,78,1,'audio','aac',NULL,22050,1),(78,79,0,'video','h264',NULL,NULL,NULL),(79,79,1,'audio','aac',NULL,22050,1),(80,80,0,'video','h264',NULL,NULL,NULL),(81,80,1,'audio','aac',NULL,44100,1),(82,81,0,'video','h264',NULL,NULL,NULL),(83,81,1,'audio','aac',NULL,44100,2),(84,83,0,'video','h264',NULL,NULL,NULL),(85,83,1,'audio','aac',NULL,22050,1),(86,84,0,'video','h264',NULL,NULL,NULL),(87,84,1,'audio','aac',NULL,22050,1),(88,85,0,'video','h264',NULL,NULL,NULL),(89,85,1,'audio','aac',NULL,44100,1),(90,86,0,'video','h264',NULL,NULL,NULL),(91,86,1,'audio','aac',NULL,44100,2),(92,87,0,'video','h264',NULL,NULL,NULL),(93,87,1,'audio','aac',NULL,22050,1),(94,88,0,'video','h264',NULL,NULL,NULL),(95,88,1,'audio','aac',NULL,22050,1),(96,89,0,'video','h264',NULL,NULL,NULL),(97,89,1,'audio','aac',NULL,22050,1),(98,90,0,'video','h264',NULL,NULL,NULL),(99,90,1,'audio','aac',NULL,44100,1),(100,91,0,'video','h264',NULL,NULL,NULL),(101,91,1,'audio','aac',NULL,44100,2),(102,95,0,'video','h264',NULL,NULL,NULL),(103,95,1,'audio','aac',NULL,22050,1),(104,96,0,'video','h264',NULL,NULL,NULL),(105,96,1,'audio','aac',NULL,44100,1),(106,97,0,'video','h264',NULL,NULL,NULL),(107,97,1,'audio','aac',NULL,44100,2),(108,99,0,'video','h264',NULL,NULL,NULL),(109,99,1,'audio','aac',NULL,22050,1),(110,100,0,'video','h264',NULL,NULL,NULL),(111,100,1,'audio','aac',NULL,22050,1),(112,101,0,'video','h264',NULL,NULL,NULL),(113,101,1,'audio','aac',NULL,44100,1),(114,102,0,'video','h264',NULL,NULL,NULL),(115,102,1,'audio','aac',NULL,44100,2),(116,103,0,'video','h264',NULL,NULL,NULL),(117,103,1,'audio','aac',NULL,22050,1);
/*!40000 ALTER TABLE `media_streams` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `model_promotions`
--

DROP TABLE IF EXISTS `model_promotions`;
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

--
-- Dumping data for table `model_promotions`
--

LOCK TABLES `model_promotions` WRITE;
/*!40000 ALTER TABLE `model_promotions` DISABLE KEYS */;
/*!40000 ALTER TABLE `model_promotions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `music_analyses`
--

DROP TABLE IF EXISTS `music_analyses`;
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

--
-- Dumping data for table `music_analyses`
--

LOCK TABLES `music_analyses` WRITE;
/*!40000 ALTER TABLE `music_analyses` DISABLE KEYS */;
INSERT INTO `music_analyses` VALUES (1,4,11,120.240,4,0.96667),(2,5,15,120.240,4,0.96667),(3,15,23,120.240,4,0.96667),(4,19,27,120.240,4,0.96667),(5,23,32,120.240,4,0.96667),(6,27,36,120.240,4,0.96667),(7,31,40,120.240,4,0.96667),(8,35,44,120.240,4,0.96667),(9,51,67,120.240,4,0.96667),(10,55,71,120.240,4,0.96667);
/*!40000 ALTER TABLE `music_analyses` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `music_sections`
--

DROP TABLE IF EXISTS `music_sections`;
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

--
-- Dumping data for table `music_sections`
--

LOCK TABLES `music_sections` WRITE;
/*!40000 ALTER TABLE `music_sections` DISABLE KEYS */;
/*!40000 ALTER TABLE `music_sections` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `narrative_events`
--

DROP TABLE IF EXISTS `narrative_events`;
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

--
-- Dumping data for table `narrative_events`
--

LOCK TABLES `narrative_events` WRITE;
/*!40000 ALTER TABLE `narrative_events` DISABLE KEYS */;
/*!40000 ALTER TABLE `narrative_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `niche_results`
--

DROP TABLE IF EXISTS `niche_results`;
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

--
-- Dumping data for table `niche_results`
--

LOCK TABLES `niche_results` WRITE;
/*!40000 ALTER TABLE `niche_results` DISABLE KEYS */;
/*!40000 ALTER TABLE `niche_results` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `niches`
--

DROP TABLE IF EXISTS `niches`;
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

--
-- Dumping data for table `niches`
--

LOCK TABLES `niches` WRITE;
/*!40000 ALTER TABLE `niches` DISABLE KEYS */;
INSERT INTO `niches` VALUES (1,NULL,'business','Business','Business, entrepreneurship, and commerce.'),(2,NULL,'education','Education','Tutorials, explainers, and skill building.'),(3,NULL,'entertainment','Entertainment','Story, humor, commentary, and culture.'),(4,NULL,'technology','Technology','Software, devices, AI, and technical workflows.'),(5,NULL,'lifestyle','Lifestyle','Health, travel, food, fashion, and daily life.');
/*!40000 ALTER TABLE `niches` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notifications`
--

DROP TABLE IF EXISTS `notifications`;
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

--
-- Dumping data for table `notifications`
--

LOCK TABLES `notifications` WRITE;
/*!40000 ALTER TABLE `notifications` DISABLE KEYS */;
INSERT INTO `notifications` VALUES (1,1,3,'approval_requested','Review requested','Review requested for Qwen integration test','2026-08-23 15:19:03.304','2026-08-23 14:22:24.421'),(2,1,3,'approval_decided','Project approved','Qwen integration test','2026-08-23 15:19:03.304','2026-08-23 14:22:24.495'),(3,9,8,'approval_requested','Review requested','Review requested for API pipeline 1787498618234',NULL,'2026-08-23 15:23:44.384'),(4,8,8,'approval_decided','Project approved','API pipeline 1787498618234','2026-08-23 15:23:44.486','2026-08-23 15:23:44.422'),(5,13,10,'approval_requested','Review requested','Review requested for API pipeline 1787498658266',NULL,'2026-08-23 15:24:23.601'),(6,12,10,'approval_decided','Project approved','API pipeline 1787498658266','2026-08-23 15:24:23.664','2026-08-23 15:24:23.629'),(7,17,12,'approval_requested','Review requested','Review requested for API pipeline 1787500540698',NULL,'2026-08-23 15:55:49.174'),(8,16,12,'approval_decided','Project approved','API pipeline 1787500540698','2026-08-23 15:55:49.316','2026-08-23 15:55:49.229'),(9,21,14,'approval_requested','Review requested','Review requested for API pipeline 1787500594211',NULL,'2026-08-23 15:56:42.571'),(10,20,14,'approval_decided','Project approved','API pipeline 1787500594211','2026-08-23 15:56:42.718','2026-08-23 15:56:42.626'),(11,25,16,'approval_requested','Review requested','Review requested for API pipeline 1787500624820',NULL,'2026-08-23 15:57:13.935'),(12,24,16,'approval_decided','Project approved','API pipeline 1787500624820','2026-08-23 15:57:14.036','2026-08-23 15:57:13.972'),(13,29,18,'approval_requested','Review requested','Review requested for API pipeline 1787500654808',NULL,'2026-08-23 15:57:42.289'),(14,28,18,'approval_decided','Project approved','API pipeline 1787500654808','2026-08-23 15:57:42.373','2026-08-23 15:57:42.323'),(15,41,30,'approval_requested','Review requested','Review requested for API pipeline 1787507123115',NULL,'2026-08-23 17:45:31.839'),(16,40,30,'approval_decided','Project approved','API pipeline 1787507123115','2026-08-23 17:45:31.934','2026-08-23 17:45:31.871'),(17,45,32,'approval_requested','Review requested','Review requested for API pipeline 1787507156971',NULL,'2026-08-23 17:46:04.224'),(18,44,32,'approval_decided','Project approved','API pipeline 1787507156971','2026-08-23 17:46:04.350','2026-08-23 17:46:04.277');
/*!40000 ALTER TABLE `notifications` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_accounts`
--

DROP TABLE IF EXISTS `oauth_accounts`;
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

--
-- Dumping data for table `oauth_accounts`
--

LOCK TABLES `oauth_accounts` WRITE;
/*!40000 ALTER TABLE `oauth_accounts` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_accounts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `performance_snapshots`
--

DROP TABLE IF EXISTS `performance_snapshots`;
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

--
-- Dumping data for table `performance_snapshots`
--

LOCK TABLES `performance_snapshots` WRITE;
/*!40000 ALTER TABLE `performance_snapshots` DISABLE KEYS */;
/*!40000 ALTER TABLE `performance_snapshots` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_accounts`
--

DROP TABLE IF EXISTS `platform_accounts`;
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

--
-- Dumping data for table `platform_accounts`
--

LOCK TABLES `platform_accounts` WRITE;
/*!40000 ALTER TABLE `platform_accounts` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_accounts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `policy_versions`
--

DROP TABLE IF EXISTS `policy_versions`;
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

--
-- Dumping data for table `policy_versions`
--

LOCK TABLES `policy_versions` WRITE;
/*!40000 ALTER TABLE `policy_versions` DISABLE KEYS */;
INSERT INTO `policy_versions` VALUES (1,1,'local-v1','candidate-v1','{\"max_candidates\": 6, \"clamp_timestamps\": true, \"require_source_evidence\": true}','2026-08-23 18:55:20.119');
/*!40000 ALTER TABLE `policy_versions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `preference_types`
--

DROP TABLE IF EXISTS `preference_types`;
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

--
-- Dumping data for table `preference_types`
--

LOCK TABLES `preference_types` WRITE;
/*!40000 ALTER TABLE `preference_types` DISABLE KEYS */;
INSERT INTO `preference_types` VALUES (1,'clip_duration','Preferred clip duration','{\"type\": \"range_ms\"}'),(2,'hook_family','Preferred hook reasoning','{\"type\": \"hook_family_id\"}'),(3,'edit_intensity','Preferred editing intensity','{\"type\": \"enum\", \"values\": [\"calm\", \"balanced\", \"energetic\"]}'),(4,'caption_style','Preferred caption style','{\"type\": \"caption_style_id\"}'),(5,'transition_density','Preferred transition density','{\"type\": \"number\"}'),(6,'beat_sync_strength','Preferred beat sync strength','{\"type\": \"enum\", \"values\": [\"subtle\", \"balanced\", \"high\"]}');
/*!40000 ALTER TABLE `preference_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `processing_jobs`
--

DROP TABLE IF EXISTS `processing_jobs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `processing_jobs` (
  `processing_job_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned DEFAULT NULL,
  `job_type_id` smallint(5) unsigned NOT NULL,
  `job_status_id` smallint(5) unsigned NOT NULL,
  `requested_by_user_id` bigint(20) unsigned NOT NULL,
  `request_id` varchar(64) DEFAULT NULL,
  `context_schema_version` varchar(32) NOT NULL DEFAULT 'context-envelope.v1',
  `priority` smallint(6) NOT NULL DEFAULT 0,
  `progress_percent` decimal(5,2) NOT NULL DEFAULT 0.00,
  `stage_key` varchar(48) NOT NULL DEFAULT 'queued',
  `attempts` smallint(5) unsigned NOT NULL DEFAULT 0,
  `input_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`input_config`)),
  `error_code` varchar(80) DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  `started_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`processing_job_id`),
  UNIQUE KEY `uq_job_requester_request` (`requested_by_user_id`,`request_id`),
  KEY `fk_job_project` (`project_id`),
  KEY `fk_job_type` (`job_type_id`),
  KEY `ix_job_queue` (`job_status_id`,`priority`,`queued_at`),
  KEY `ix_job_video_status` (`video_id`,`job_status_id`,`queued_at`),
  KEY `fk_job_video_project` (`video_id`,`project_id`),
  CONSTRAINT `fk_job_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_job_requester` FOREIGN KEY (`requested_by_user_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `fk_job_status` FOREIGN KEY (`job_status_id`) REFERENCES `job_statuses` (`job_status_id`),
  CONSTRAINT `fk_job_type` FOREIGN KEY (`job_type_id`) REFERENCES `job_types` (`job_type_id`),
  CONSTRAINT `fk_job_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=45 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `processing_jobs`
--

LOCK TABLES `processing_jobs` WRITE;
/*!40000 ALTER TABLE `processing_jobs` DISABLE KEYS */;
INSERT INTO `processing_jobs` VALUES (2,1,1,4,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Test full local pipeline\",\"min_duration_ms\":1000,\"max_duration_ms\":15000,\"candidate_count\":2,\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:55:59.267','2026-08-23 12:56:11.834','2026-08-23 12:56:23.622'),(3,2,2,4,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"Instagram Reels\",\"objective\":\"Grow reach\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":4,\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 19:04:10.284','2026-08-23 13:04:11.618','2026-08-23 13:04:18.003'),(4,3,3,4,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Favor a truthful outcome-oriented hook and a complete standalone payoff.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote the full video\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":1,\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 19:07:14.788','2026-08-23 13:07:15.077','2026-08-23 13:10:35.871'),(5,3,3,4,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Favor a truthful outcome-oriented hook and a complete standalone payoff.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote the full video\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":1,\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 19:14:07.348','2026-08-23 13:14:18.624','2026-08-23 13:15:13.528'),(6,3,3,4,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Favor a truthful outcome-oriented hook and a complete standalone payoff.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote the full video\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":1,\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 19:18:18.215','2026-08-23 13:18:23.647','2026-08-23 13:18:45.591'),(7,3,3,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":6,\"render_job_id\":6}',NULL,NULL,'2026-08-23 13:52:00.926','2026-08-23 13:52:27.052','2026-08-23 13:52:34.798'),(8,3,3,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":7,\"render_job_id\":7}',NULL,NULL,'2026-08-23 13:58:47.067','2026-08-23 13:58:47.135','2026-08-23 13:58:57.531'),(9,3,3,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":8,\"render_job_id\":8,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 14:06:02.254','2026-08-23 14:06:03.974','2026-08-23 14:06:08.991'),(10,3,3,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":9,\"render_job_id\":9,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 14:07:40.159','2026-08-23 14:07:41.006','2026-08-23 14:07:46.509'),(11,3,3,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":10,\"render_job_id\":10,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 14:14:42.388','2026-08-23 14:14:49.215','2026-08-23 14:14:58.757'),(12,2,2,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":11,\"render_job_id\":11,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:15:21.231','2026-08-23 15:15:22.530','2026-08-23 15:15:25.310'),(13,4,4,4,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Audit fixture: favor visual evidence and keep every claim grounded.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote the full video\",\"min_duration_ms\":3000,\"max_duration_ms\":15000,\"candidate_count\":4,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:16:37.871','2026-08-23 15:16:39.769','2026-08-23 15:16:48.236'),(14,6,5,4,3,4,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:22:55.716','2026-08-23 15:22:56.466','2026-08-23 15:22:58.730'),(15,8,6,4,3,8,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:23:39.982','2026-08-23 15:23:41.012','2026-08-23 15:23:43.326'),(16,8,6,5,3,8,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":15,\"render_job_id\":15,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:23:44.615','2026-08-23 15:23:45.360','2026-08-23 15:23:46.377'),(17,10,7,4,3,12,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:24:20.072','2026-08-23 15:24:20.635','2026-08-23 15:24:22.600'),(18,10,7,5,3,12,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":17,\"render_job_id\":17,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:24:23.812','2026-08-23 15:24:24.620','2026-08-23 15:24:25.509'),(19,3,3,5,3,1,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":18,\"render_job_id\":18,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:54:50.131','2026-08-23 15:54:51.608','2026-08-23 15:55:05.375'),(20,12,8,4,3,16,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:55:42.593','2026-08-23 15:55:43.566','2026-08-23 15:55:48.261'),(21,12,8,5,3,16,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":20,\"render_job_id\":20,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:55:49.493','2026-08-23 15:55:50.285','2026-08-23 15:55:51.031'),(22,14,9,4,3,20,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:56:35.965','2026-08-23 15:56:37.221','2026-08-23 15:56:41.547'),(23,14,9,5,3,20,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":22,\"render_job_id\":22,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:56:42.914','2026-08-23 15:56:43.590','2026-08-23 15:56:44.325'),(24,16,10,4,3,24,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:57:06.593','2026-08-23 15:57:08.450','2026-08-23 15:57:12.669'),(25,16,10,5,3,24,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":24,\"render_job_id\":24,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:57:14.173','2026-08-23 15:57:14.739','2026-08-23 15:57:15.492'),(26,18,11,4,3,28,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 15:57:36.511','2026-08-23 15:57:37.619','2026-08-23 15:57:41.332'),(27,18,11,5,3,28,NULL,'context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":26,\"render_job_id\":26,\"beat_sync_strength\":\"high\"}',NULL,NULL,'2026-08-23 15:57:42.534','2026-08-23 15:57:43.356','2026-08-23 15:57:44.211'),(28,19,16,4,3,32,'slice-implicit-1787506853385','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-implicit-1787506853385\",\"user_id\":32,\"workspace_id\":25,\"project_id\":19,\"video_id\":16,\"media_asset_id\":47,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"All platforms\",\"objective\":\"Grow reach\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":1,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 17:40:58.039','2026-08-23 17:40:59.448','2026-08-23 17:41:12.236'),(29,23,21,4,4,34,'slice-generate-1787506900758','context-envelope.v1',0,95.00,'failed',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-generate-1787506900758\",\"user_id\":34,\"workspace_id\":27,\"project_id\":23,\"video_id\":21,\"media_asset_id\":53,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Identity QA\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":5,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}','IntegrityError','(1452, \'Cannot add or update a child row: a foreign key constraint fails (`clip_saas`.`render_jobs`, CONSTRAINT `fk_render_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE)\')','2026-08-23 17:41:41.847','2026-08-23 17:41:42.110','2026-08-23 17:41:46.337'),(30,25,25,4,3,36,'slice-generate-1787507027011','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-generate-1787507027011\",\"user_id\":36,\"workspace_id\":29,\"project_id\":25,\"video_id\":25,\"media_asset_id\":57,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Identity QA\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":5,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 17:43:48.677','2026-08-23 17:43:49.146','2026-08-23 17:43:57.130'),(31,27,29,4,3,38,'slice-generate-1787507060319','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-generate-1787507060319\",\"user_id\":38,\"workspace_id\":31,\"project_id\":27,\"video_id\":29,\"media_asset_id\":62,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Identity QA\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":5,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 17:44:21.351','2026-08-23 17:44:22.219','2026-08-23 17:44:26.828'),(32,30,32,4,3,40,'fc4428f680c4c11fc0aeb73e62076b55','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"fc4428f680c4c11fc0aeb73e62076b55\",\"user_id\":40,\"workspace_id\":33,\"project_id\":30,\"video_id\":32,\"media_asset_id\":66,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 17:45:24.750','2026-08-23 17:45:25.665','2026-08-23 17:45:30.671'),(33,30,32,5,3,40,'9a01b131c0faf64179a7f292333e0e5f','context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":32,\"render_job_id\":32,\"beat_sync_strength\":\"high\",\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"9a01b131c0faf64179a7f292333e0e5f\",\"user_id\":40,\"workspace_id\":33,\"project_id\":30,\"video_id\":32,\"media_asset_id\":66,\"clip_candidate_id\":18,\"edit_version_id\":32}}',NULL,NULL,'2026-08-23 17:45:32.073','2026-08-23 17:45:32.704','2026-08-23 17:45:33.535'),(34,32,33,4,3,44,'a6aa1825f25dac11da6de5a42e6bd9a2','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"Use only visible evidence.\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"a6aa1825f25dac11da6de5a42e6bd9a2\",\"user_id\":44,\"workspace_id\":36,\"project_id\":32,\"video_id\":33,\"media_asset_id\":70,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Promote full video\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":2,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"energetic\"}',NULL,NULL,'2026-08-23 17:45:58.502','2026-08-23 17:45:59.690','2026-08-23 17:46:03.371'),(35,32,33,5,3,44,'e864fd3fb09bbc5e828c4e45104e5dd0','context-envelope.v1',0,100.00,'complete',1,'{\"edit_version_id\":34,\"render_job_id\":34,\"beat_sync_strength\":\"high\",\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"e864fd3fb09bbc5e828c4e45104e5dd0\",\"user_id\":44,\"workspace_id\":36,\"project_id\":32,\"video_id\":33,\"media_asset_id\":70,\"clip_candidate_id\":19,\"edit_version_id\":34}}',NULL,NULL,'2026-08-23 17:46:04.597','2026-08-23 17:46:05.383','2026-08-23 17:46:06.259'),(36,33,35,4,3,48,'slice-generate-1787507778776','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-generate-1787507778776\",\"user_id\":48,\"workspace_id\":39,\"project_id\":33,\"video_id\":35,\"media_asset_id\":75,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Identity QA\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":5,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 17:56:21.138','2026-08-23 17:56:21.429','2026-08-23 17:56:26.400'),(37,35,39,4,3,50,'slice-generate-1787507803168','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-generate-1787507803168\",\"user_id\":50,\"workspace_id\":41,\"project_id\":35,\"video_id\":39,\"media_asset_id\":80,\"clip_candidate_id\":null,\"edit_version_id\":null},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Identity QA\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":5,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 17:56:44.285','2026-08-23 17:56:44.478','2026-08-23 17:56:48.359'),(38,37,43,4,3,52,'snapshot-generation-1787509609403','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"snapshot-generation-1787509609403\",\"user_id\":52,\"workspace_id\":43,\"project_id\":37,\"video_id\":43,\"media_asset_id\":85,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":3,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"project\",\"objective\":\"Snapshot B objective\",\"objective_source\":\"video\",\"min_duration_ms\":15000,\"min_duration_ms_source\":\"project\",\"max_duration_ms\":45000,\"max_duration_ms_source\":\"project\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Snapshot B objective\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":3,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:26:52.214','2026-08-23 18:32:06.522','2026-08-23 18:32:12.230'),(39,37,42,4,3,52,'batch-child:92e1202d32a3645d4d79eb42a1b7065e23c99a9778ce4b1f','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"batch-child:92e1202d32a3645d4d79eb42a1b7065e23c99a9778ce4b1f\",\"user_id\":52,\"workspace_id\":43,\"project_id\":37,\"video_id\":42,\"media_asset_id\":84,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":4,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"project\",\"objective\":\"Changed after snapshot\",\"objective_source\":\"project\",\"min_duration_ms\":15000,\"min_duration_ms_source\":\"project\",\"max_duration_ms\":45000,\"max_duration_ms_source\":\"project\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Changed after snapshot\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":3,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:26:52.752','2026-08-23 18:32:13.686','2026-08-23 18:32:18.093'),(40,37,43,4,3,52,'batch-child:8370e9e132869b5fdeba10c7b5641871a1be62d61b1ebba0','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"batch-child:8370e9e132869b5fdeba10c7b5641871a1be62d61b1ebba0\",\"user_id\":52,\"workspace_id\":43,\"project_id\":37,\"video_id\":43,\"media_asset_id\":85,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":4,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"project\",\"objective\":\"Snapshot B objective\",\"objective_source\":\"video\",\"min_duration_ms\":15000,\"min_duration_ms_source\":\"project\",\"max_duration_ms\":45000,\"max_duration_ms_source\":\"project\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Snapshot B objective\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":3,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:26:52.799','2026-08-23 18:32:19.619','2026-08-23 18:32:21.891'),(41,42,51,4,3,56,'slice-generate-1787509971102','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"slice-generate-1787509971102\",\"user_id\":56,\"workspace_id\":47,\"project_id\":42,\"video_id\":51,\"media_asset_id\":96,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":1,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"request\",\"objective\":\"Identity QA\",\"objective_source\":\"request\",\"min_duration_ms\":1000,\"min_duration_ms_source\":\"request\",\"max_duration_ms\":5000,\"max_duration_ms_source\":\"request\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Identity QA\",\"min_duration_ms\":1000,\"max_duration_ms\":5000,\"candidate_count\":5,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:32:52.432','2026-08-23 18:32:52.891','2026-08-23 18:32:56.841'),(42,44,55,4,3,58,'snapshot-generation-1787509982494','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"snapshot-generation-1787509982494\",\"user_id\":58,\"workspace_id\":49,\"project_id\":44,\"video_id\":55,\"media_asset_id\":101,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":3,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"project\",\"objective\":\"Snapshot B objective\",\"objective_source\":\"video\",\"min_duration_ms\":15000,\"min_duration_ms_source\":\"project\",\"max_duration_ms\":45000,\"max_duration_ms_source\":\"project\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Snapshot B objective\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":3,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:33:03.801','2026-08-23 18:41:08.387','2026-08-23 18:41:16.006'),(43,44,54,4,3,58,'batch-child:4727c78d41c2084f1642ba833e1b754d730d5d63ed830148','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"batch-child:4727c78d41c2084f1642ba833e1b754d730d5d63ed830148\",\"user_id\":58,\"workspace_id\":49,\"project_id\":44,\"video_id\":54,\"media_asset_id\":100,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":4,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"project\",\"objective\":\"Changed after snapshot\",\"objective_source\":\"project\",\"min_duration_ms\":15000,\"min_duration_ms_source\":\"project\",\"max_duration_ms\":45000,\"max_duration_ms_source\":\"project\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Changed after snapshot\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":3,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:33:04.133','2026-08-23 18:41:16.019','2026-08-23 18:41:19.236'),(44,44,55,4,3,58,'batch-child:9a888ba678bf0bf2a5763c0af002d56d9d10bf6261c3a0eb','context-envelope.v1',0,100.00,'complete',1,'{\"niche\":\"Detect automatically\",\"additional_instructions\":\"\",\"allow_generated_hooks\":true,\"allow_b_roll\":true,\"context\":{\"schema_version\":\"context-envelope.v1\",\"request_id\":\"batch-child:9a888ba678bf0bf2a5763c0af002d56d9d10bf6261c3a0eb\",\"user_id\":58,\"workspace_id\":49,\"project_id\":44,\"video_id\":55,\"media_asset_id\":101,\"clip_candidate_id\":null,\"edit_version_id\":null},\"resolved_settings\":{\"schema_version\":\"project-settings.v1\",\"project_defaults_revision\":4,\"target_platform\":\"YouTube Shorts\",\"target_platform_source\":\"project\",\"objective\":\"Snapshot B objective\",\"objective_source\":\"video\",\"min_duration_ms\":15000,\"min_duration_ms_source\":\"project\",\"max_duration_ms\":45000,\"max_duration_ms_source\":\"project\",\"edit_intensity\":\"balanced\",\"edit_intensity_source\":\"project\"},\"target_platform\":\"YouTube Shorts\",\"objective\":\"Snapshot B objective\",\"min_duration_ms\":15000,\"max_duration_ms\":45000,\"candidate_count\":3,\"clip_count_mode\":\"fixed\",\"edit_intensity\":\"balanced\"}',NULL,NULL,'2026-08-23 18:33:04.139','2026-08-23 18:41:19.242','2026-08-23 18:41:20.587');
/*!40000 ALTER TABLE `processing_jobs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_assets`
--

DROP TABLE IF EXISTS `project_assets`;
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

--
-- Dumping data for table `project_assets`
--

LOCK TABLES `project_assets` WRITE;
/*!40000 ALTER TABLE `project_assets` DISABLE KEYS */;
INSERT INTO `project_assets` VALUES (1,1,1,0),(2,3,1,0),(2,15,3,0),(3,5,1,0),(3,11,3,0),(4,17,1,0),(6,19,1,0),(6,20,3,0),(8,22,1,0),(8,23,3,0),(10,26,1,0),(10,27,3,0),(12,31,1,0),(12,32,3,0),(14,35,1,0),(14,36,3,0),(16,39,1,0),(16,40,3,0),(18,43,1,0),(18,44,3,0),(19,47,1,0),(20,48,1,0),(21,49,1,0),(22,51,1,0),(23,52,1,0),(23,53,1,1),(23,54,1,2),(24,55,1,0),(25,56,1,0),(25,57,1,1),(25,58,1,2),(26,60,1,0),(27,61,1,0),(27,62,1,1),(27,63,1,2),(28,65,1,0),(30,66,1,0),(30,67,3,0),(32,70,1,0),(32,71,3,0),(33,74,1,0),(33,75,1,1),(33,76,1,2),(34,78,1,0),(35,79,1,0),(35,80,1,1),(35,81,1,2),(36,83,1,0),(37,84,1,0),(37,85,1,1),(37,86,1,2),(38,87,1,0),(39,88,1,0),(40,89,1,0),(40,90,1,1),(40,91,1,2),(42,95,1,0),(42,96,1,1),(42,97,1,2),(43,99,1,0),(44,100,1,0),(44,101,1,1),(44,102,1,2),(45,103,1,0);
/*!40000 ALTER TABLE `project_assets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_comments`
--

DROP TABLE IF EXISTS `project_comments`;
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

--
-- Dumping data for table `project_comments`
--

LOCK TABLES `project_comments` WRITE;
/*!40000 ALTER TABLE `project_comments` DISABLE KEYS */;
INSERT INTO `project_comments` VALUES (1,3,1,NULL,'Phase 4 persisted review workflow test',5000,'2026-08-23 14:22:24.372',NULL),(2,8,8,NULL,'Automated local API audit note.',500,'2026-08-23 15:23:44.253','2026-08-23 15:23:44.299'),(3,10,12,NULL,'Automated local API audit note.',500,'2026-08-23 15:24:23.497','2026-08-23 15:24:23.531'),(4,12,16,NULL,'Automated local API audit note.',500,'2026-08-23 15:55:48.999','2026-08-23 15:55:49.094'),(5,14,20,NULL,'Automated local API audit note.',500,'2026-08-23 15:56:42.398','2026-08-23 15:56:42.500'),(6,16,24,NULL,'Automated local API audit note.',500,'2026-08-23 15:57:13.825','2026-08-23 15:57:13.888'),(7,18,28,NULL,'Automated local API audit note.',500,'2026-08-23 15:57:42.173','2026-08-23 15:57:42.251'),(8,30,40,NULL,'Automated local API audit note.',500,'2026-08-23 17:45:31.713','2026-08-23 17:45:31.774'),(9,32,44,NULL,'Automated local API audit note.',500,'2026-08-23 17:46:04.113','2026-08-23 17:46:04.163');
/*!40000 ALTER TABLE `project_comments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_defaults`
--

DROP TABLE IF EXISTS `project_defaults`;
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

--
-- Dumping data for table `project_defaults`
--

LOCK TABLES `project_defaults` WRITE;
/*!40000 ALTER TABLE `project_defaults` DISABLE KEYS */;
INSERT INTO `project_defaults` VALUES (1,1,'YouTube Shorts','Test the full local pipeline',15000,45000,'balanced',1,'2026-08-24 00:21:05.579'),(2,1,'Instagram Reels','Grow reach',15000,45000,'balanced',1,'2026-08-24 00:21:05.579'),(3,1,'YouTube Shorts','Promote the full video',15000,45000,'balanced',1,'2026-08-24 00:21:05.579'),(4,1,'YouTube Shorts','Promote the full video',15000,45000,'balanced',1,'2026-08-24 00:21:05.579'),(5,1,'YouTube Shorts','Audit',15000,45000,'balanced',4,'2026-08-24 00:21:05.579'),(6,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',4,'2026-08-24 00:21:05.579'),(7,1,'YouTube Shorts','Audit',15000,45000,'balanced',8,'2026-08-24 00:21:05.579'),(8,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',8,'2026-08-24 00:21:05.579'),(9,1,'YouTube Shorts','Audit',15000,45000,'balanced',12,'2026-08-24 00:21:05.579'),(10,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',12,'2026-08-24 00:21:05.579'),(11,1,'YouTube Shorts','Audit',15000,45000,'balanced',16,'2026-08-24 00:21:05.579'),(12,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',16,'2026-08-24 00:21:05.579'),(13,1,'YouTube Shorts','Audit',15000,45000,'balanced',20,'2026-08-24 00:21:05.579'),(14,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',20,'2026-08-24 00:21:05.579'),(15,1,'YouTube Shorts','Audit',15000,45000,'balanced',24,'2026-08-24 00:21:05.579'),(16,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',24,'2026-08-24 00:21:05.579'),(17,1,'YouTube Shorts','Audit',15000,45000,'balanced',28,'2026-08-24 00:21:05.579'),(18,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',28,'2026-08-24 00:21:05.579'),(19,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',32,'2026-08-24 00:21:05.579'),(20,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',32,'2026-08-24 00:21:05.579'),(21,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',32,'2026-08-24 00:21:05.579'),(22,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',32,'2026-08-24 00:21:05.579'),(23,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',34,'2026-08-24 00:21:05.579'),(24,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',34,'2026-08-24 00:21:05.579'),(25,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',36,'2026-08-24 00:21:05.579'),(26,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',36,'2026-08-24 00:21:05.579'),(27,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',38,'2026-08-24 00:21:05.579'),(28,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',38,'2026-08-24 00:21:05.579'),(29,1,'YouTube Shorts','Audit',15000,45000,'balanced',40,'2026-08-24 00:21:05.579'),(30,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',40,'2026-08-24 00:21:05.579'),(31,1,'YouTube Shorts','Audit',15000,45000,'balanced',44,'2026-08-24 00:21:05.579'),(32,1,'YouTube Shorts','Audit full local pipeline',15000,45000,'balanced',44,'2026-08-24 00:21:05.579'),(33,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',48,'2026-08-24 00:21:05.579'),(34,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',48,'2026-08-24 00:21:05.579'),(35,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',50,'2026-08-24 00:21:05.579'),(36,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',50,'2026-08-24 00:21:05.579'),(37,4,'YouTube Shorts','Changed after snapshot',15000,45000,'balanced',52,'2026-08-23 18:26:52.276'),(38,1,'All platforms','Grow reach',15000,45000,'balanced',52,'2026-08-23 18:26:52.983'),(39,1,'All platforms','Grow reach',15000,45000,'balanced',54,'2026-08-23 18:29:30.047'),(40,2,'All platforms','Concurrent B',15000,45000,'balanced',55,'2026-08-23 18:29:57.105'),(42,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',56,'2026-08-23 18:32:51.825'),(43,1,'YouTube Shorts','Identity isolation QA',15000,45000,'balanced',56,'2026-08-23 18:32:57.287'),(44,4,'YouTube Shorts','Changed after snapshot',15000,45000,'balanced',58,'2026-08-23 18:33:03.845'),(45,1,'All platforms','Grow reach',15000,45000,'balanced',58,'2026-08-23 18:33:04.275');
/*!40000 ALTER TABLE `project_defaults` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_statuses`
--

DROP TABLE IF EXISTS `project_statuses`;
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

--
-- Dumping data for table `project_statuses`
--

LOCK TABLES `project_statuses` WRITE;
/*!40000 ALTER TABLE `project_statuses` DISABLE KEYS */;
INSERT INTO `project_statuses` VALUES (1,'draft','Draft'),(2,'analyzing','Analyzing'),(3,'ready','Ready'),(4,'editing','Editing'),(5,'rendering','Rendering'),(6,'complete','Complete'),(7,'failed','Failed');
/*!40000 ALTER TABLE `project_statuses` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_tags`
--

DROP TABLE IF EXISTS `project_tags`;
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

--
-- Dumping data for table `project_tags`
--

LOCK TABLES `project_tags` WRITE;
/*!40000 ALTER TABLE `project_tags` DISABLE KEYS */;
/*!40000 ALTER TABLE `project_tags` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_video_setting_overrides`
--

DROP TABLE IF EXISTS `project_video_setting_overrides`;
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

--
-- Dumping data for table `project_video_setting_overrides`
--

LOCK TABLES `project_video_setting_overrides` WRITE;
/*!40000 ALTER TABLE `project_video_setting_overrides` DISABLE KEYS */;
INSERT INTO `project_video_setting_overrides` VALUES (43,'objective','\"Snapshot B objective\"',52,'2026-08-23 18:26:52.192'),(55,'objective','\"Snapshot B objective\"',58,'2026-08-23 18:33:03.779');
/*!40000 ALTER TABLE `project_video_setting_overrides` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `project_videos`
--

DROP TABLE IF EXISTS `project_videos`;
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
) ENGINE=InnoDB AUTO_INCREMENT=58 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `project_videos`
--

LOCK TABLES `project_videos` WRITE;
/*!40000 ALTER TABLE `project_videos` DISABLE KEYS */;
INSERT INTO `project_videos` VALUES (1,1,1,'upload-test.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(2,2,3,'upload-test.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(3,3,5,'video1.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(4,4,17,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(5,6,19,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(6,8,22,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(7,10,26,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(8,12,31,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(9,14,35,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(10,16,39,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(11,18,43,'scene-silence.mp4',0,'fixed',3,'ready','2026-08-23 23:37:20.120','2026-08-23 23:37:20.120',NULL),(16,19,47,'Source A — scene silence',0,'fixed',1,'archived','2026-08-23 17:40:56.849','2026-08-23 17:41:13.187','2026-08-23 17:41:13.187'),(17,20,48,'Source B — exact worker target',0,'fixed',3,'uploaded','2026-08-23 17:40:57.123','2026-08-23 17:40:57.123',NULL),(18,21,49,'Source C — Shopify excerpt',0,'fixed',3,'uploaded','2026-08-23 17:40:57.568','2026-08-23 17:40:57.568',NULL),(19,22,51,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 17:41:13.479','2026-08-23 17:41:13.479',NULL),(20,23,52,'Source A — scene silence',2,'fixed',1,'archived','2026-08-23 17:41:41.283','2026-08-23 17:41:42.755','2026-08-23 17:41:42.755'),(21,23,53,'Source B — renamed but same identity',1,'fixed',5,'analyzing','2026-08-23 17:41:41.384','2026-08-23 17:41:41.853',NULL),(22,23,54,'Source C — Shopify excerpt',0,'fixed',5,'uploaded','2026-08-23 17:41:41.584','2026-08-23 17:41:41.775',NULL),(23,24,55,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 17:41:42.908','2026-08-23 17:41:42.908',NULL),(24,25,56,'Source A — scene silence',2,'fixed',1,'archived','2026-08-23 17:43:47.576','2026-08-23 17:43:57.406','2026-08-23 17:43:57.406'),(25,25,57,'Source B — renamed but same identity',1,'fixed',5,'ready','2026-08-23 17:43:47.744','2026-08-23 17:43:57.129',NULL),(26,25,58,'Source C — Shopify excerpt',0,'fixed',5,'uploaded','2026-08-23 17:43:48.109','2026-08-23 17:43:48.556',NULL),(27,26,60,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 17:43:57.579','2026-08-23 17:43:57.579',NULL),(28,27,61,'Source A — scene silence',2,'fixed',1,'archived','2026-08-23 17:44:20.839','2026-08-23 17:44:27.191','2026-08-23 17:44:27.191'),(29,27,62,'Source B — renamed but same identity',1,'fixed',5,'ready','2026-08-23 17:44:20.932','2026-08-23 17:44:26.827',NULL),(30,27,63,'Source C — Shopify excerpt',0,'fixed',5,'uploaded','2026-08-23 17:44:21.112','2026-08-23 17:44:21.293',NULL),(31,28,65,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 17:44:27.305','2026-08-23 17:44:27.305',NULL),(32,30,66,'scene-silence',0,'fixed',2,'ready','2026-08-23 17:45:24.468','2026-08-23 17:45:30.669',NULL),(33,32,70,'scene-silence',0,'fixed',2,'ready','2026-08-23 17:45:58.283','2026-08-23 17:46:03.369',NULL),(34,33,74,'Source A — scene silence',2,'fixed',1,'archived','2026-08-23 17:56:20.507','2026-08-23 17:56:27.140','2026-08-23 17:56:27.140'),(35,33,75,'Source B — renamed but same identity',1,'fixed',5,'ready','2026-08-23 17:56:20.636','2026-08-23 17:56:26.399',NULL),(36,33,76,'Source C — Shopify excerpt',0,'fixed',5,'uploaded','2026-08-23 17:56:20.875','2026-08-23 17:56:21.057',NULL),(37,34,78,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 17:56:27.353','2026-08-23 17:56:27.353',NULL),(38,35,79,'Source A — scene silence',2,'fixed',1,'archived','2026-08-23 17:56:43.734','2026-08-23 17:56:48.802','2026-08-23 17:56:48.802'),(39,35,80,'Source B — renamed but same identity',1,'fixed',5,'ready','2026-08-23 17:56:43.885','2026-08-23 17:56:48.358',NULL),(40,35,81,'Source C — Shopify excerpt',0,'fixed',5,'uploaded','2026-08-23 17:56:44.074','2026-08-23 17:56:44.224',NULL),(41,36,83,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 17:56:48.933','2026-08-23 17:56:48.933',NULL),(42,37,84,'A scene silence',2,'fixed',3,'ready','2026-08-23 18:26:51.576','2026-08-23 18:32:18.091',NULL),(43,37,85,'B renamed identity',1,'fixed',3,'ready','2026-08-23 18:26:51.698','2026-08-23 18:32:12.228',NULL),(44,37,86,'C sibling source',0,'fixed',3,'archived','2026-08-23 18:26:51.877','2026-08-23 18:26:52.562','2026-08-23 18:26:52.562'),(45,38,87,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 18:26:52.994','2026-08-23 18:26:52.994',NULL),(46,39,88,'Concurrent source',0,'fixed',3,'uploaded','2026-08-23 18:29:30.414','2026-08-23 18:29:30.414',NULL),(47,40,89,'Concurrent source',1,'fixed',3,'archived','2026-08-23 18:29:56.392','2026-08-23 18:29:57.228','2026-08-23 18:29:57.228'),(48,40,90,'Race sibling B',0,'fixed',3,'uploaded','2026-08-23 18:29:56.642','2026-08-23 18:29:56.956',NULL),(49,40,91,'Race sibling C',2,'fixed',3,'uploaded','2026-08-23 18:29:56.857','2026-08-23 18:29:56.857',NULL),(50,42,95,'Source A — scene silence',2,'fixed',1,'archived','2026-08-23 18:32:51.832','2026-08-23 18:32:57.173','2026-08-23 18:32:57.173'),(51,42,96,'Source B — renamed but same identity',1,'fixed',3,'ready','2026-08-23 18:32:51.946','2026-08-23 18:32:56.840',NULL),(52,42,97,'Source C — Shopify excerpt',0,'fixed',5,'uploaded','2026-08-23 18:32:52.179','2026-08-23 18:32:52.365',NULL),(53,43,99,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 18:32:57.291','2026-08-23 18:32:57.291',NULL),(54,44,100,'A scene silence',1,'fixed',3,'ready','2026-08-23 18:33:03.203','2026-08-23 18:41:19.235',NULL),(55,44,101,'B renamed identity',0,'fixed',3,'ready','2026-08-23 18:33:03.335','2026-08-23 18:41:16.000',NULL),(56,44,102,'C sibling source',0,'fixed',3,'archived','2026-08-23 18:33:03.517','2026-08-23 18:33:03.973','2026-08-23 18:33:03.973'),(57,45,103,'Legacy single source',0,'fixed',3,'uploaded','2026-08-23 18:33:04.281','2026-08-23 18:33:04.281',NULL);
/*!40000 ALTER TABLE `project_videos` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `projects`
--

DROP TABLE IF EXISTS `projects`;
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
) ENGINE=InnoDB AUTO_INCREMENT=47 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `projects`
--

LOCK TABLES `projects` WRITE;
/*!40000 ALTER TABLE `projects` DISABLE KEYS */;
INSERT INTO `projects` VALUES (1,1,NULL,3,1,NULL,'T3 synthetic upload','Test the full local pipeline','YouTube Shorts',0,'2026-08-23 18:55:38.134','2026-08-23 18:56:23.620',NULL),(2,1,NULL,3,1,NULL,'upload-test','Grow reach','Instagram Reels',0,'2026-08-23 19:04:10.216','2026-08-23 15:15:25.305',NULL),(3,1,NULL,3,1,NULL,'Qwen integration test','Promote the full video','YouTube Shorts',0,'2026-08-23 19:07:08.037','2026-08-23 15:55:05.371',NULL),(4,1,NULL,3,1,NULL,'scene-silence','Promote the full video','YouTube Shorts',0,'2026-08-23 15:16:37.836','2026-08-23 15:16:48.232',NULL),(5,4,NULL,1,4,NULL,'API draft 1787498573799','Audit','YouTube Shorts',0,'2026-08-23 15:22:55.286','2026-08-23 15:22:55.286',NULL),(6,4,NULL,3,4,NULL,'API pipeline 1787498573799','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:22:55.483','2026-08-23 15:22:58.728',NULL),(7,7,NULL,1,8,NULL,'API draft 1787498618234','Audit','YouTube Shorts',0,'2026-08-23 15:23:39.565','2026-08-23 15:23:39.565',NULL),(8,7,NULL,3,8,NULL,'API pipeline 1787498618234','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:23:39.779','2026-08-23 15:23:46.363',NULL),(9,10,NULL,1,12,NULL,'API draft 1787498658266','Audit','YouTube Shorts',0,'2026-08-23 15:24:19.613','2026-08-23 15:24:19.613',NULL),(10,10,NULL,3,12,NULL,'API pipeline 1787498658266','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:24:19.809','2026-08-23 15:24:25.508',NULL),(11,13,NULL,1,16,NULL,'API draft 1787500540698','Audit','YouTube Shorts',0,'2026-08-23 15:55:42.183','2026-08-23 15:55:42.183',NULL),(12,13,NULL,3,16,NULL,'API pipeline 1787500540698','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:55:42.366','2026-08-23 15:55:51.030',NULL),(13,16,NULL,1,20,NULL,'API draft 1787500594211','Audit','YouTube Shorts',0,'2026-08-23 15:56:35.590','2026-08-23 15:56:35.590',NULL),(14,16,NULL,3,20,NULL,'API pipeline 1787500594211','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:56:35.754','2026-08-23 15:56:44.322',NULL),(15,19,NULL,1,24,NULL,'API draft 1787500624820','Audit','YouTube Shorts',0,'2026-08-23 15:57:06.206','2026-08-23 15:57:06.206',NULL),(16,19,NULL,3,24,NULL,'API pipeline 1787500624820','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:57:06.383','2026-08-23 15:57:15.489',NULL),(17,22,NULL,1,28,NULL,'API draft 1787500654808','Audit','YouTube Shorts',0,'2026-08-23 15:57:36.087','2026-08-23 15:57:36.087',NULL),(18,22,NULL,3,28,NULL,'API pipeline 1787500654808','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 15:57:36.259','2026-08-23 15:57:44.207',NULL),(19,25,NULL,3,32,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:40:56.828','2026-08-23 17:41:12.217',NULL),(20,25,NULL,1,32,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:40:57.116','2026-08-23 17:40:57.116',NULL),(21,25,NULL,1,32,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:40:57.488','2026-08-23 17:40:57.488',NULL),(22,25,NULL,1,32,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:41:13.460','2026-08-23 17:41:13.460',NULL),(23,27,NULL,2,34,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:41:41.281','2026-08-23 17:41:41.854',NULL),(24,27,NULL,1,34,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:41:42.902','2026-08-23 17:41:42.902',NULL),(25,29,NULL,3,36,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:43:47.567','2026-08-23 17:43:57.128',NULL),(26,29,NULL,1,36,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:43:57.566','2026-08-23 17:43:57.566',NULL),(27,31,NULL,3,38,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:44:20.834','2026-08-23 17:44:26.826',NULL),(28,31,NULL,1,38,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:44:27.299','2026-08-23 17:44:27.299',NULL),(29,33,NULL,1,40,NULL,'API draft 1787507123115','Audit','YouTube Shorts',0,'2026-08-23 17:45:24.295','2026-08-23 17:45:24.295',NULL),(30,33,NULL,3,40,NULL,'API pipeline 1787507123115','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 17:45:24.464','2026-08-23 17:45:33.533',NULL),(31,36,NULL,1,44,NULL,'API draft 1787507156971','Audit','YouTube Shorts',0,'2026-08-23 17:45:58.108','2026-08-23 17:45:58.108',NULL),(32,36,NULL,3,44,NULL,'API pipeline 1787507156971','Audit full local pipeline','YouTube Shorts',0,'2026-08-23 17:45:58.278','2026-08-23 17:46:06.258',NULL),(33,39,NULL,3,48,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:56:20.493','2026-08-23 17:56:26.398',NULL),(34,39,NULL,1,48,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:56:27.347','2026-08-23 17:56:27.347',NULL),(35,41,NULL,3,50,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:56:43.730','2026-08-23 17:56:48.356',NULL),(36,41,NULL,1,50,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',0,'2026-08-23 17:56:48.928','2026-08-23 17:56:48.928',NULL),(37,43,NULL,3,52,'empty-project-1787509609403','Empty project acceptance','Changed after snapshot','YouTube Shorts',5,'2026-08-23 18:26:50.036','2026-08-23 18:32:12.227',NULL),(38,43,NULL,1,52,NULL,'Project management slice','Grow reach','All platforms',1,'2026-08-23 18:26:52.981','2026-08-23 18:26:53.003',NULL),(39,45,NULL,1,54,'concurrent-create-1787509769591','Concurrent project','Grow reach','All platforms',1,'2026-08-23 18:29:30.044','2026-08-23 18:29:30.415',NULL),(40,46,NULL,1,55,'concurrent-create-1787509795006','Concurrent project','Concurrent B','All platforms',5,'2026-08-23 18:29:55.454','2026-08-23 18:29:57.228',NULL),(42,47,NULL,3,56,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',5,'2026-08-23 18:32:51.823','2026-08-23 18:32:57.174',NULL),(43,47,NULL,1,56,NULL,'Three source identity project','Identity isolation QA','YouTube Shorts',1,'2026-08-23 18:32:57.287','2026-08-23 18:32:57.292',NULL),(44,49,NULL,3,58,'empty-project-1787509982494','Empty project acceptance','Changed after snapshot','YouTube Shorts',7,'2026-08-23 18:33:02.909','2026-08-23 18:41:15.997',NULL),(45,49,NULL,1,58,NULL,'Project management slice','Grow reach','All platforms',1,'2026-08-23 18:33:04.273','2026-08-23 18:33:04.283',NULL);
/*!40000 ALTER TABLE `projects` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `publication_jobs`
--

DROP TABLE IF EXISTS `publication_jobs`;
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

--
-- Dumping data for table `publication_jobs`
--

LOCK TABLES `publication_jobs` WRITE;
/*!40000 ALTER TABLE `publication_jobs` DISABLE KEYS */;
/*!40000 ALTER TABLE `publication_jobs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `publication_targets`
--

DROP TABLE IF EXISTS `publication_targets`;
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

--
-- Dumping data for table `publication_targets`
--

LOCK TABLES `publication_targets` WRITE;
/*!40000 ALTER TABLE `publication_targets` DISABLE KEYS */;
/*!40000 ALTER TABLE `publication_targets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `reframe_keyframes`
--

DROP TABLE IF EXISTS `reframe_keyframes`;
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

--
-- Dumping data for table `reframe_keyframes`
--

LOCK TABLES `reframe_keyframes` WRITE;
/*!40000 ALTER TABLE `reframe_keyframes` DISABLE KEYS */;
INSERT INTO `reframe_keyframes` VALUES (1,10,0,0.492708,0.341667,1.3500),(2,10,1000,0.529427,0.343981,1.3500),(3,10,2000,0.524740,0.348611,1.3500),(4,10,3000,0.496354,0.356481,1.3500),(5,10,4000,0.489063,0.358333,1.3500),(6,10,5000,0.509375,0.340741,1.3500),(7,10,6000,0.514583,0.330556,1.3500),(8,10,7000,0.508594,0.611574,1.3500),(9,10,10000,0.510677,0.325463,1.1743),(10,10,11000,0.516927,0.348611,1.1261),(11,10,12000,0.498958,0.413889,1.0000),(12,10,13000,0.505208,0.409259,1.0000),(13,18,0,0.492708,0.341667,1.3500),(14,18,1000,0.529427,0.343981,1.3500),(15,18,2000,0.524740,0.348611,1.3500),(16,18,3000,0.496354,0.356481,1.3500),(17,18,4000,0.489063,0.358333,1.3500),(18,18,5000,0.509375,0.340741,1.3500),(19,18,6000,0.514583,0.330556,1.3500),(20,18,7000,0.508594,0.611574,1.3500),(21,18,10000,0.510677,0.325463,1.1743),(22,18,11000,0.516927,0.348611,1.1261),(23,18,12000,0.498958,0.413889,1.0000),(24,18,13000,0.505208,0.409259,1.0000);
/*!40000 ALTER TABLE `reframe_keyframes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `reframe_tracks`
--

DROP TABLE IF EXISTS `reframe_tracks`;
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
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reframe_tracks`
--

LOCK TABLES `reframe_tracks` WRITE;
/*!40000 ALTER TABLE `reframe_tracks` DISABLE KEYS */;
INSERT INTO `reframe_tracks` VALUES (1,1,'9:16','auto'),(2,2,'9:16','auto'),(3,3,'9:16','auto'),(4,4,'9:16','auto'),(5,5,'9:16','auto'),(6,6,'9:16','auto'),(7,7,'9:16','auto'),(8,8,'9:16','auto'),(9,9,'9:16','auto'),(10,10,'9:16','face'),(11,11,'9:16','face'),(12,12,'9:16','auto'),(13,13,'9:16','auto'),(14,14,'9:16','auto'),(15,15,'9:16','face'),(16,16,'9:16','auto'),(17,17,'9:16','face'),(18,18,'9:16','auto'),(19,19,'9:16','auto'),(20,20,'9:16','face'),(21,21,'9:16','auto'),(22,22,'9:16','face'),(23,23,'9:16','auto'),(24,24,'9:16','face'),(25,25,'9:16','auto'),(26,26,'9:16','face'),(27,27,'9:16','auto'),(29,29,'9:16','auto'),(30,30,'9:16','auto'),(31,31,'9:16','auto'),(32,32,'9:16','face'),(33,33,'9:16','auto'),(34,34,'9:16','face'),(35,35,'9:16','auto'),(36,36,'9:16','auto'),(37,37,'9:16','auto'),(38,38,'9:16','auto'),(39,39,'9:16','auto'),(40,40,'9:16','auto'),(41,41,'9:16','auto'),(42,42,'9:16','auto'),(43,43,'9:16','auto');
/*!40000 ALTER TABLE `reframe_tracks` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `render_jobs`
--

DROP TABLE IF EXISTS `render_jobs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `render_jobs` (
  `render_job_id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `project_id` bigint(20) unsigned NOT NULL,
  `video_id` bigint(20) unsigned NOT NULL,
  `edit_version_id` bigint(20) unsigned NOT NULL,
  `render_preset_id` bigint(20) unsigned NOT NULL,
  `processing_job_id` bigint(20) unsigned DEFAULT NULL,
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
  CONSTRAINT `fk_render_job_edit_version` FOREIGN KEY (`edit_version_id`) REFERENCES `edit_versions` (`edit_version_id`),
  CONSTRAINT `fk_render_job_preset` FOREIGN KEY (`render_preset_id`) REFERENCES `render_presets` (`render_preset_id`),
  CONSTRAINT `fk_render_job_processing` FOREIGN KEY (`processing_job_id`) REFERENCES `processing_jobs` (`processing_job_id`) ON DELETE SET NULL,
  CONSTRAINT `fk_render_project` FOREIGN KEY (`project_id`) REFERENCES `projects` (`project_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_render_video_project` FOREIGN KEY (`video_id`, `project_id`) REFERENCES `project_videos` (`video_id`, `project_id`)
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `render_jobs`
--

LOCK TABLES `render_jobs` WRITE;
/*!40000 ALTER TABLE `render_jobs` DISABLE KEYS */;
INSERT INTO `render_jobs` VALUES (1,1,1,1,1,2,'succeeded','2026-08-23 18:56:23.609','2026-08-23 12:56:23.609'),(2,2,2,2,1,3,'succeeded','2026-08-23 19:04:17.962','2026-08-23 13:04:17.962'),(3,3,3,3,1,4,'succeeded','2026-08-23 19:10:35.832','2026-08-23 13:10:35.832'),(4,3,3,4,1,5,'succeeded','2026-08-23 19:15:13.462','2026-08-23 13:15:13.462'),(5,3,3,5,1,6,'succeeded','2026-08-23 19:18:45.551','2026-08-23 13:18:45.551'),(6,3,3,6,1,7,'succeeded','2026-08-23 13:52:00.928','2026-08-23 13:52:34.813'),(7,3,3,7,1,8,'succeeded','2026-08-23 13:58:47.070','2026-08-23 13:58:57.545'),(8,3,3,8,1,9,'succeeded','2026-08-23 14:06:02.260','2026-08-23 14:06:08.994'),(9,3,3,9,1,10,'succeeded','2026-08-23 14:07:40.159','2026-08-23 14:07:46.527'),(10,3,3,10,1,11,'succeeded','2026-08-23 14:14:42.390','2026-08-23 14:14:58.758'),(11,2,2,11,1,12,'succeeded','2026-08-23 15:15:21.236','2026-08-23 15:15:25.314'),(12,4,4,12,1,13,'succeeded','2026-08-23 15:16:48.209','2026-08-23 15:16:48.243'),(13,6,5,13,1,14,'succeeded','2026-08-23 15:22:58.719','2026-08-23 15:22:58.732'),(14,8,6,14,1,15,'succeeded','2026-08-23 15:23:43.309','2026-08-23 15:23:43.332'),(15,8,6,15,1,16,'succeeded','2026-08-23 15:23:44.617','2026-08-23 15:23:46.381'),(16,10,7,16,1,17,'succeeded','2026-08-23 15:24:22.572','2026-08-23 15:24:22.607'),(17,10,7,17,1,18,'succeeded','2026-08-23 15:24:23.813','2026-08-23 15:24:25.510'),(18,3,3,18,1,19,'succeeded','2026-08-23 15:54:50.134','2026-08-23 15:55:05.378'),(19,12,8,19,1,20,'succeeded','2026-08-23 15:55:48.252','2026-08-23 15:55:48.262'),(20,12,8,20,1,21,'succeeded','2026-08-23 15:55:49.495','2026-08-23 15:55:51.031'),(21,14,9,21,1,22,'succeeded','2026-08-23 15:56:41.533','2026-08-23 15:56:41.554'),(22,14,9,22,1,23,'succeeded','2026-08-23 15:56:42.917','2026-08-23 15:56:44.326'),(23,16,10,23,1,24,'succeeded','2026-08-23 15:57:12.634','2026-08-23 15:57:12.683'),(24,16,10,24,1,25,'succeeded','2026-08-23 15:57:14.174','2026-08-23 15:57:15.492'),(25,18,11,25,1,26,'succeeded','2026-08-23 15:57:41.315','2026-08-23 15:57:41.333'),(26,18,11,26,1,27,'succeeded','2026-08-23 15:57:42.536','2026-08-23 15:57:44.212'),(27,19,16,27,1,28,'succeeded','2026-08-23 17:41:12.192','2026-08-23 17:41:12.249'),(29,25,25,29,1,30,'succeeded','2026-08-23 17:43:57.118','2026-08-23 17:43:57.131'),(30,27,29,30,1,31,'succeeded','2026-08-23 17:44:26.818','2026-08-23 17:44:26.829'),(31,30,32,31,1,32,'succeeded','2026-08-23 17:45:30.645','2026-08-23 17:45:30.680'),(32,30,32,32,1,33,'succeeded','2026-08-23 17:45:32.074','2026-08-23 17:45:33.536'),(33,32,33,33,1,34,'succeeded','2026-08-23 17:46:03.358','2026-08-23 17:46:03.374'),(34,32,33,34,1,35,'succeeded','2026-08-23 17:46:04.602','2026-08-23 17:46:06.260'),(35,33,35,35,1,36,'succeeded','2026-08-23 17:56:26.390','2026-08-23 17:56:26.401'),(36,35,39,36,1,37,'succeeded','2026-08-23 17:56:48.349','2026-08-23 17:56:48.362'),(37,37,43,37,1,38,'succeeded','2026-08-23 18:32:12.215','2026-08-23 18:32:12.231'),(38,37,42,38,1,39,'succeeded','2026-08-23 18:32:18.074','2026-08-23 18:32:18.095'),(39,37,43,39,1,40,'succeeded','2026-08-23 18:32:21.881','2026-08-23 18:32:21.893'),(40,42,51,40,1,41,'succeeded','2026-08-23 18:32:56.831','2026-08-23 18:32:56.845'),(41,44,55,41,1,42,'succeeded','2026-08-23 18:41:15.973','2026-08-23 18:41:16.013'),(42,44,54,42,1,43,'succeeded','2026-08-23 18:41:19.229','2026-08-23 18:41:19.237'),(43,44,55,43,1,44,'succeeded','2026-08-23 18:41:20.575','2026-08-23 18:41:20.589');
/*!40000 ALTER TABLE `render_jobs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `render_outputs`
--

DROP TABLE IF EXISTS `render_outputs`;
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
) ENGINE=InnoDB AUTO_INCREMENT=43 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `render_outputs`
--

LOCK TABLES `render_outputs` WRITE;
/*!40000 ALTER TABLE `render_outputs` DISABLE KEYS */;
INSERT INTO `render_outputs` VALUES (1,1,2,'preview','2026-08-23 18:56:23.614'),(2,2,4,'preview','2026-08-23 19:04:17.983'),(3,3,6,'preview','2026-08-23 19:10:35.851'),(4,4,7,'preview','2026-08-23 19:15:13.499'),(5,5,8,'preview','2026-08-23 19:18:45.572'),(6,6,9,'video','2026-08-23 13:52:34.791'),(7,7,10,'video','2026-08-23 13:58:57.520'),(8,8,12,'video','2026-08-23 14:06:08.983'),(9,9,13,'video','2026-08-23 14:07:46.496'),(10,10,14,'video','2026-08-23 14:14:58.744'),(11,11,16,'video','2026-08-23 15:15:25.302'),(12,12,18,'preview','2026-08-23 15:16:48.223'),(13,13,21,'preview','2026-08-23 15:22:58.723'),(14,14,24,'preview','2026-08-23 15:23:43.317'),(15,15,25,'video','2026-08-23 15:23:46.360'),(16,16,28,'preview','2026-08-23 15:24:22.585'),(17,17,29,'video','2026-08-23 15:24:25.508'),(18,18,30,'video','2026-08-23 15:55:05.354'),(19,19,33,'preview','2026-08-23 15:55:48.255'),(20,20,34,'video','2026-08-23 15:55:51.029'),(21,21,37,'preview','2026-08-23 15:56:41.537'),(22,22,38,'video','2026-08-23 15:56:44.313'),(23,23,41,'preview','2026-08-23 15:57:12.643'),(24,24,42,'video','2026-08-23 15:57:15.488'),(25,25,45,'preview','2026-08-23 15:57:41.323'),(26,26,46,'video','2026-08-23 15:57:44.200'),(27,27,50,'preview','2026-08-23 17:41:12.205'),(28,29,59,'preview','2026-08-23 17:43:57.124'),(29,30,64,'preview','2026-08-23 17:44:26.823'),(30,31,68,'preview','2026-08-23 17:45:30.660'),(31,32,69,'video','2026-08-23 17:45:33.528'),(32,33,72,'preview','2026-08-23 17:46:03.363'),(33,34,73,'video','2026-08-23 17:46:06.257'),(34,35,77,'preview','2026-08-23 17:56:26.395'),(35,36,82,'preview','2026-08-23 17:56:48.354'),(36,37,92,'preview','2026-08-23 18:32:12.223'),(37,38,93,'preview','2026-08-23 18:32:18.083'),(38,39,94,'preview','2026-08-23 18:32:21.885'),(39,40,98,'preview','2026-08-23 18:32:56.837'),(40,41,104,'preview','2026-08-23 18:41:15.988'),(41,42,105,'preview','2026-08-23 18:41:19.231'),(42,43,106,'preview','2026-08-23 18:41:20.583');
/*!40000 ALTER TABLE `render_outputs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `render_presets`
--

DROP TABLE IF EXISTS `render_presets`;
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

--
-- Dumping data for table `render_presets`
--

LOCK TABLES `render_presets` WRITE;
/*!40000 ALTER TABLE `render_presets` DISABLE KEYS */;
INSERT INTO `render_presets` VALUES (1,1,'Vertical preview 720p',720,1280,30.000,'libx264','aac',2500,'{\"pixel_format\": \"yuv420p\", \"movflags\": \"faststart\", \"version\": \"vertical-720x1280-h264-v1\"}');
/*!40000 ALTER TABLE `render_presets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `roles`
--

DROP TABLE IF EXISTS `roles`;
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

--
-- Dumping data for table `roles`
--

LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES (1,'owner','Owner'),(2,'admin','Administrator'),(3,'editor','Editor'),(4,'reviewer','Reviewer'),(5,'viewer','Viewer');
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `schema_migrations`
--

DROP TABLE IF EXISTS `schema_migrations`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `schema_migrations` (
  `migration_name` varchar(191) NOT NULL,
  `applied_at` datetime(3) NOT NULL DEFAULT current_timestamp(3),
  PRIMARY KEY (`migration_name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `schema_migrations`
--

LOCK TABLES `schema_migrations` WRITE;
/*!40000 ALTER TABLE `schema_migrations` DISABLE KEYS */;
INSERT INTO `schema_migrations` VALUES ('20260823_phase1.sql','2026-08-23 19:48:55.608'),('20260823_phase2_audio.sql','2026-08-23 20:01:49.988'),('20260823_phase4_collaboration.sql','2026-08-23 20:20:39.060'),('20260823_phase5_caption_quality.sql','2026-08-23 21:46:37.479'),('20260823_phase6_video_context.sql','2026-08-23 23:37:20.653'),('20260824_phase7_project_management.sql','2026-08-24 00:21:05.733');
/*!40000 ALTER TABLE `schema_migrations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `score_types`
--

DROP TABLE IF EXISTS `score_types`;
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

--
-- Dumping data for table `score_types`
--

LOCK TABLES `score_types` WRITE;
/*!40000 ALTER TABLE `score_types` DISABLE KEYS */;
INSERT INTO `score_types` VALUES (1,'hook_strength','Hook strength','Opening curiosity, promise, tension, or proof grounded in source truth.'),(2,'standalone_clarity','Standalone clarity','How well the clip makes sense without the full video.'),(3,'payoff','Payoff','Strength and completeness of the delivered result or insight.'),(4,'retention','Retention potential','Expected ability to hold attention through the clip.'),(5,'visual_dynamics','Visual dynamics','Usable scene, speaker, and motion variety.'),(6,'platform_fit','Platform fit','Fit for target platform, aspect, duration, and audience.'),(7,'truthfulness','Truthfulness','How accurately the hook and edit represent the source.');
/*!40000 ALTER TABLE `score_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `shot_events`
--

DROP TABLE IF EXISTS `shot_events`;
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
) ENGINE=InnoDB AUTO_INCREMENT=38 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `shot_events`
--

LOCK TABLES `shot_events` WRITE;
/*!40000 ALTER TABLE `shot_events` DISABLE KEYS */;
INSERT INTO `shot_events` VALUES (1,7,0,2000,'start',0.75000),(2,7,2000,4000,'cut',0.75000),(3,10,0,2000,'start',0.75000),(4,10,2000,4000,'cut',0.75000),(5,13,0,2000,'start',0.75000),(6,13,2000,4000,'cut',0.75000),(7,17,0,2000,'start',0.75000),(8,17,2000,4000,'cut',0.75000),(9,21,0,2000,'start',0.75000),(10,21,2000,4000,'cut',0.75000),(11,25,0,2000,'start',0.75000),(12,25,2000,4000,'cut',0.75000),(13,29,0,2000,'start',0.75000),(14,29,2000,4000,'cut',0.75000),(15,33,0,2000,'start',0.75000),(16,33,2000,4000,'cut',0.75000),(17,37,0,2000,'start',0.75000),(18,37,2000,4000,'cut',0.75000),(19,40,0,2000,'start',0.75000),(20,40,2000,4000,'cut',0.75000),(21,43,0,2000,'start',0.75000),(22,46,0,2000,'start',0.75000),(23,49,0,2000,'start',0.75000),(24,49,2000,4000,'cut',0.75000),(25,53,0,2000,'start',0.75000),(26,53,2000,4000,'cut',0.75000),(27,57,0,2000,'start',0.75000),(28,60,0,2000,'start',0.75000),(29,63,0,2000,'start',0.75000),(30,66,0,2000,'start',0.75000),(31,66,2000,4000,'cut',0.75000),(32,68,0,2000,'start',0.75000),(33,71,0,2000,'start',0.75000),(34,74,0,2000,'start',0.75000),(35,77,0,2000,'start',0.75000),(36,77,2000,4000,'cut',0.75000),(37,79,0,2000,'start',0.75000);
/*!40000 ALTER TABLE `shot_events` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `system_policies`
--

DROP TABLE IF EXISTS `system_policies`;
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

--
-- Dumping data for table `system_policies`
--

LOCK TABLES `system_policies` WRITE;
/*!40000 ALTER TABLE `system_policies` DISABLE KEYS */;
INSERT INTO `system_policies` VALUES (1,'grounded-clip-generation','Grounded clip generation','generation');
/*!40000 ALTER TABLE `system_policies` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `tags`
--

DROP TABLE IF EXISTS `tags`;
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

--
-- Dumping data for table `tags`
--

LOCK TABLES `tags` WRITE;
/*!40000 ALTER TABLE `tags` DISABLE KEYS */;
/*!40000 ALTER TABLE `tags` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `training_consents`
--

DROP TABLE IF EXISTS `training_consents`;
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

--
-- Dumping data for table `training_consents`
--

LOCK TABLES `training_consents` WRITE;
/*!40000 ALTER TABLE `training_consents` DISABLE KEYS */;
INSERT INTO `training_consents` VALUES (1,1,1,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 14:18:22.513',NULL),(2,1,1,'feedback_and_derived_text','withdrawn','2026-08-23','2026-08-23 15:17:51.421',1),(3,1,1,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:17:52.090',2),(4,8,7,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:23:44.027',NULL),(5,12,10,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:24:23.349',NULL),(6,16,13,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:55:48.768',NULL),(7,20,16,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:56:42.110',NULL),(8,24,19,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:57:13.587',NULL),(9,28,22,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 15:57:41.999',NULL),(10,40,33,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 17:45:31.562',NULL),(11,44,36,'feedback_and_derived_text','granted','2026-08-23','2026-08-23 17:46:03.928',NULL);
/*!40000 ALTER TABLE `training_consents` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `training_examples`
--

DROP TABLE IF EXISTS `training_examples`;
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

--
-- Dumping data for table `training_examples`
--

LOCK TABLES `training_examples` WRITE;
/*!40000 ALTER TABLE `training_examples` DISABLE KEYS */;
INSERT INTO `training_examples` VALUES (1,1,1,'ranking','ranking-feedback-v1','{\"candidate_id\":5,\"project_id\":3,\"duration_ms\":15000,\"action\":\"liked\",\"title\":\"The Truth About Passive Income from AI-Generated Shopify Stores\",\"hook_text\":\"People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 14:18:22.616'),(2,2,2,'ranking','ranking-feedback-v1','{\"candidate_id\":2,\"project_id\":2,\"duration_ms\":2000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 14:58:59.734'),(3,3,3,'ranking','ranking-feedback-v1','{\"candidate_id\":2,\"project_id\":2,\"duration_ms\":2000,\"action\":\"disliked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":0}','pending',NULL,NULL,'2026-08-23 14:59:00.627'),(4,4,4,'ranking','ranking-feedback-v1','{\"candidate_id\":8,\"project_id\":8,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 15:23:44.118'),(5,6,5,'ranking','ranking-feedback-v1','{\"candidate_id\":9,\"project_id\":10,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 15:24:23.406'),(6,8,6,'ranking','ranking-feedback-v1','{\"candidate_id\":10,\"project_id\":12,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 15:55:48.856'),(7,10,7,'ranking','ranking-feedback-v1','{\"candidate_id\":11,\"project_id\":14,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 15:56:42.201'),(8,12,8,'ranking','ranking-feedback-v1','{\"candidate_id\":12,\"project_id\":16,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 15:57:13.700'),(9,14,9,'ranking','ranking-feedback-v1','{\"candidate_id\":13,\"project_id\":18,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 15:57:42.073'),(10,16,10,'ranking','ranking-feedback-v1','{\"candidate_id\":18,\"project_id\":30,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 17:45:31.619'),(11,18,11,'ranking','ranking-feedback-v1','{\"candidate_id\":19,\"project_id\":32,\"duration_ms\":4000,\"action\":\"liked\",\"title\":\"Source video preview\",\"hook_text\":\"A quick look at this video.\"}','{\"preference_target\":1}','pending',NULL,NULL,'2026-08-23 17:46:03.988');
/*!40000 ALTER TABLE `training_examples` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `training_labels`
--

DROP TABLE IF EXISTS `training_labels`;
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

--
-- Dumping data for table `training_labels`
--

LOCK TABLES `training_labels` WRITE;
/*!40000 ALTER TABLE `training_labels` DISABLE KEYS */;
INSERT INTO `training_labels` VALUES (1,1,'preference_target','1','explicit_user_rating',0.43000),(2,2,'preference_target','1','explicit_user_rating',0.51000),(3,3,'preference_target','0','explicit_user_rating',0.59000),(4,4,'preference_target','1','explicit_user_rating',0.43000),(5,5,'preference_target','1','explicit_user_rating',0.43000),(6,6,'preference_target','1','explicit_user_rating',0.43000),(7,7,'preference_target','1','explicit_user_rating',0.43000),(8,8,'preference_target','1','explicit_user_rating',0.43000),(9,9,'preference_target','1','explicit_user_rating',0.43000),(10,10,'preference_target','1','explicit_user_rating',0.43000),(11,11,'preference_target','1','explicit_user_rating',0.43000);
/*!40000 ALTER TABLE `training_labels` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `training_runs`
--

DROP TABLE IF EXISTS `training_runs`;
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

--
-- Dumping data for table `training_runs`
--

LOCK TABLES `training_runs` WRITE;
/*!40000 ALTER TABLE `training_runs` DISABLE KEYS */;
/*!40000 ALTER TABLE `training_runs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `transcript_segments`
--

DROP TABLE IF EXISTS `transcript_segments`;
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

--
-- Dumping data for table `transcript_segments`
--

LOCK TABLES `transcript_segments` WRITE;
/*!40000 ALTER TABLE `transcript_segments` DISABLE KEYS */;
INSERT INTO `transcript_segments` VALUES (1,3,1,0,7300,NULL,'People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores',0.91502),(2,3,2,7300,9360,NULL,'I\'ve made millions of dollars with drugs',0.91502),(3,3,3,9360,12160,NULL,'I\'ve been in for more hundreds of thousands of dollars with air',0.91502),(4,3,4,12160,14440,NULL,'I\'ve come to Dallas a date sector from home',0.91502),(5,3,5,14440,16880,NULL,'Our dollars are day from this side hustle',0.91502),(6,3,6,16880,20940,NULL,'I\'ve been $600,000 this month or not',0.91502),(7,3,7,20940,24060,NULL,'Apparently anyone can do this from anywhere in the world',0.91502),(8,3,8,24060,26200,NULL,'But is this too good to be true?',0.91502),(9,3,9,26200,31940,NULL,'Well today I want to put it to the test by only using free tools to make a Shopify store',0.97472),(10,3,10,31940,34800,NULL,'And see how many products I can sell online',0.97472),(11,3,11,34800,37420,NULL,'But I\'m setting myself three rules',0.97472),(12,3,12,37420,40360,NULL,'Number one, I must use free AI tools',0.97472),(13,3,13,40360,44380,NULL,'And keep the total cost of the shop creation to under $1',0.97472),(14,3,14,44380,47880,NULL,'Number two, I have to be able to do it all from my laptop',0.97472),(15,3,15,47880,51500,NULL,'And number three, I need to finish it in less than an hour',0.97472),(16,3,16,51500,53580,NULL,'Okay, start the timer',0.97472),(17,3,17,55480,58240,NULL,'Right, I\'ve got a list of steps to complete',0.98164),(18,3,18,58240,63440,NULL,'The first thing on my plan is to find a free AI tool to create our Shopify store',0.98164),(19,3,19,63440,66420,NULL,'Now, I\'ve done quite a lot of searching around',0.98164),(20,3,20,66420,69000,NULL,'And the best one I found is build your store',0.98164),(21,3,21,69000,72260,NULL,'It claims to be able to build a Shopify store for us',0.98164),(22,3,22,72260,76100,NULL,'Unless I sell other people\'s products without needing our own inventory',0.98164),(23,3,23,76100,78480,NULL,'Or doing any of the work ourselves',0.98164),(24,3,24,78480,81200,NULL,'The idea is when the store receives an order',0.98164),(25,3,25,81200,83780,NULL,'The product is shipped directly to the customer',0.97653),(26,3,26,83780,87560,NULL,'Which allows us to make a profit without any more work on our end',0.97653),(27,3,27,87560,88860,NULL,'If you want to follow along',0.97653),(28,3,28,88860,92640,NULL,'Feel free to head down to the description of the video and click the top link',0.97653),(29,3,29,92640,94700,NULL,'So I\'ve loaded up my agent',0.97653),(30,3,30,94700,97920,NULL,'Now I\'m going to click this button here that says',0.97653),(31,3,31,97920,102280,NULL,'Build my free store because that is actually what we want it to do',0.97653),(32,3,32,102280,106480,NULL,'Now they\'re asking for my full name which is of course Mark Tilbury',0.97653),(33,3,33,106480,108600,NULL,'And they want an email address',0.97653),(34,3,34,110710,112210,NULL,'And to pick a password',0.97767),(35,3,35,113470,114870,NULL,'Right, that\'s done',0.97767),(36,3,36,114870,116750,NULL,'And then just click next',0.97767),(37,3,37,116750,118770,NULL,'Now it\'s asking me to choose a niche',0.97767),(38,3,38,118770,121270,NULL,'You have six options here to choose from',0.97767),(39,3,39,121270,125590,NULL,'Fashion and apparel, pets, electronics and gadgets, home and garden',0.97767),(40,3,40,125590,128550,NULL,'Sports and fitness and finally an option for',0.97767),(41,3,41,128550,132390,NULL,'I\'m not sure, lots of people would just pick something they\'re interested in',0.97767),(42,3,42,132390,135350,NULL,'However, it\'s best to approach this with a business mind',0.97767),(43,3,43,135350,139730,NULL,'And think to yourself, what do you confidently know that has a large market?',0.97767),(44,3,44,139730,142410,NULL,'Honestly, all of these options are pretty good',0.97574),(45,3,45,142410,145550,NULL,'However, I\'m just going to go for sport and fitness',0.97574),(46,3,46,145550,150050,NULL,'Because my son is always a box-in or running or in the gym',0.97574),(47,3,47,150050,153530,NULL,'So I\'m pretty sure there\'s a big demand for these types of products',0.97574),(48,3,48,153530,155350,NULL,'Especially amongst younger people',0.97574),(49,3,49,155350,158670,NULL,'I\'ve even heard that Gen Z and now meeting people at running clubs',0.97574),(50,3,50,158670,162350,NULL,'Instead of nightclubs, very different from back in my day, that\'s for sure',0.97574),(51,3,51,162350,164870,NULL,'Right, that\'s the first one of my list',0.97574),(52,3,52,164870,167850,NULL,'The next thing on my list is to customize the store',0.97574),(53,3,53,167850,169870,NULL,'And make it appealing to our customers',0.98531),(54,3,54,169870,173230,NULL,'Now, there are six banners on here to choose from',0.98531),(55,3,55,173230,176970,NULL,'So let\'s go through them and find out what suits our store best',0.98531),(56,3,56,176970,179810,NULL,'The first one has a lot of different sporting items',0.98531),(57,3,57,179810,181670,NULL,'Which may seem good',0.98531),(58,3,58,181670,184090,NULL,'But if we don\'t end up selling those products',0.98531),(59,3,59,184090,185570,NULL,'It could confuse our customers',0.98531),(60,3,60,185570,187170,NULL,'So we\'ll skip that one',0.98531),(61,3,61,187170,189690,NULL,'Then there\'s this one with just a woman on our own',0.98531),(62,3,62,189690,190950,NULL,'While it\'s a nice design',0.98531),(63,3,63,190950,193730,NULL,'It doesn\'t really represent our entire audience',0.98531),(64,3,64,193730,196850,NULL,'And we want our store to appeal to both men and women',0.98531),(65,3,65,196850,200050,NULL,'So, using this logic, the bottom right one',0.97247),(66,3,66,200050,201650,NULL,'Also feels well',0.97247),(67,3,67,202210,203930,NULL,'A bit too female only',0.97247),(68,3,68,203930,205130,NULL,'So we\'re past on that',0.97247),(69,3,69,205130,206650,NULL,'So I have these remaining three',0.97247),(70,3,70,206650,208790,NULL,'I think the bottom left one works great',0.97247),(71,3,71,208790,212110,NULL,'And the middle right one pops really nicely with the sunset',0.97247),(72,3,72,212110,215950,NULL,'Which could help grab attention and create a positive first impression',0.97247),(73,3,73,215950,220030,NULL,'Remember the banners are the first thing our customers will see when they land on our store',0.97247),(74,3,74,220030,221710,NULL,'So it\'s important they reflect',0.97247),(75,3,75,221710,223930,NULL,'What we\'re about and what we\'re offering',0.97247),(76,3,76,223930,226670,NULL,'If you don\'t feel like any of these work for you',0.98222),(77,3,77,226670,229750,NULL,'Then don\'t worry because you can always change them later on',0.98222),(78,3,78,229750,231110,NULL,'Now that we\'ve chosen our banners',0.98222),(79,3,79,231110,232250,NULL,'Let\'s hit continue',0.98222),(80,3,80,232250,234450,NULL,'And move on to the next step',0.98222),(81,3,81,234450,236230,NULL,'To let the AI build our store',0.98222),(82,3,82,236230,238710,NULL,'We need to set up a free Shopify account',0.98222),(83,3,83,238710,241270,NULL,'So that\'s the next thing on my list',0.98222),(84,3,84,241270,245090,NULL,'The first thing I\'m going to do is click on access Shopify',0.98222),(85,3,85,245090,247030,NULL,'Which opens up in a new tab',0.98222),(86,3,86,247030,249630,NULL,'Now I\'m going to type in my email address',0.98222),(87,3,87,251950,254630,NULL,'And then hit start free trial',0.98222),(88,3,88,254630,256590,NULL,'Then I just need to pick a password',0.98467),(89,3,89,258710,261670,NULL,'And click create Shopify account',0.98467),(90,3,90,261670,266150,NULL,'Now as you can see Shopify is now asking us a few setup questions',0.98467),(91,3,91,266150,269870,NULL,'But since AI is going to handle most of the work for us',0.98467),(92,3,92,269870,270910,NULL,'We can just select',0.98467),(93,3,93,270910,273890,NULL,'I don\'t want help setting up to save us time',0.98467),(94,3,94,273890,277410,NULL,'Now it\'s asking us to choose a plan for when the free trial ends',0.98467),(95,3,95,277410,279970,NULL,'The basic plan looks good enough for what we\'re building',0.98467),(96,3,96,279970,281930,NULL,'As it\'s designed for solo entrepreneurs',0.98467),(97,3,97,281930,284790,NULL,'And it\'s also the most popular option',0.98467),(98,3,98,284790,287550,NULL,'So I\'m just going to go ahead and select that one',0.98251),(99,3,99,287550,290490,NULL,'Then I quickly add in my payment details',0.98251),(100,3,100,290490,292750,NULL,'So we\'re already when the trial ends',0.98251),(101,3,101,292750,294390,NULL,'But don\'t worry right now',0.98251),(102,3,102,294390,295930,NULL,'Because it\'s completely free',0.98251),(103,3,103,295930,296950,NULL,'And after the trial',0.98251),(104,3,104,296950,300470,NULL,'It\'s just one pound or one dollar per month for the first three months',0.98251),(105,3,105,300470,302270,NULL,'As we\'re not paying anything right now',0.98251),(106,3,106,302270,304670,NULL,'This doesn\'t count towards our one dollar budget',0.98251),(107,3,107,304670,307730,NULL,'I know we probably have to pay it before we get some sales in',0.98251),(108,3,108,307730,310010,NULL,'But technically I haven\'t paid it yet',0.98251),(109,3,109,310010,312150,NULL,'So I think you can let me off with this one',0.98251),(110,3,110,312150,313670,NULL,'Once that\'s all set up',0.98215),(111,3,111,313670,316650,NULL,'Shopify takes us to this dashboard for our new store',0.98215),(112,3,112,316650,318310,NULL,'Where we can manage everything',0.98215),(113,3,113,318310,321210,NULL,'Now it does look pretty confusing',0.98215),(114,3,114,321210,322230,NULL,'But that\'s fine',0.98215),(115,3,115,322230,324530,NULL,'As we won\'t have too much to do in here ourselves',0.98215),(116,3,116,324530,327710,NULL,'Because soon the AI will be taken control',0.98215),(117,3,117,327710,329250,NULL,'That sounded pretty scary',0.98215),(118,3,118,329250,332910,NULL,'I hope this AI stuff doesn\'t lead us into a terminator situation',0.98215),(119,3,119,332910,335690,NULL,'Now we need to install the build your store app',0.98215),(120,3,120,335690,337950,NULL,'This might seem like it\'s getting a bit confusing',0.98215),(121,3,121,337950,340670,NULL,'But after this it gets a whole lot easier',0.98215),(122,3,122,340670,343550,NULL,'So I\'m going to click access Shopify again',0.97444),(123,3,123,343550,345550,NULL,'Which opens another tab',0.97444),(124,3,124,345550,349350,NULL,'On this page I\'m going to click the install button',0.97444),(125,3,125,349350,351750,NULL,'To add the app to our Shopify account',0.97444),(126,3,126,351750,355570,NULL,'With this done I can click create my custom store',0.97444),(127,3,127,355570,358430,NULL,'Now we just need to give the AI a bit of time to work',0.97444),(128,3,128,358430,361450,NULL,'It\'s magic and build a store website for us in the background',0.97444),(129,3,129,361450,364490,NULL,'Which account the results later to see what it\'s created',0.97444),(130,3,130,364490,368110,NULL,'But for now let\'s keep things moving and jump onto the next step',0.97444),(131,3,131,368110,372050,NULL,'Right the next thing on my list is to find some winning products for our store',0.98193),(132,3,132,372050,376550,NULL,'This is so important because the right products can make or break the store',0.98193),(133,3,133,376550,382110,NULL,'They attract customers, drive sales and ultimately set us apart from our competition',0.98193),(134,3,134,382110,384890,NULL,'To make this as easy and efficient as possible',0.98193),(135,3,135,384890,387370,NULL,'We\'re going to register for Auto DS',0.98193),(136,3,136,387370,392270,NULL,'This tool does the heavy lifting for us by selecting products that are proven to sell',0.98193),(137,3,137,392270,396290,NULL,'It also takes care of pricing, uploading professional photos',0.98193),(138,3,138,396290,401190,NULL,'And once we start making sales it will also ship the products directly to our customers',0.97421),(139,3,139,401190,406710,NULL,'I\'m going to go back to the build your store website and select register to Auto DS',0.97421),(140,3,140,406710,410470,NULL,'This gives us the option to either sign up with a Google account',0.97421),(141,3,141,410470,412790,NULL,'Or to enter your details manually',0.97421),(142,3,142,412790,418010,NULL,'Just make sure that you use the same email address you use for Shopify and build your store',0.97421),(143,3,143,418010,419610,NULL,'To keep everything linked',0.97421),(144,3,144,419610,423750,NULL,'Okay, so now it\'s asking me where will we be selling?',0.97421),(145,3,145,423750,426610,NULL,'So of course I\'m choosing Shopify',0.98195),(146,3,146,427190,428970,NULL,'Now we need to pick the right plan',0.98195),(147,3,147,428970,433610,NULL,'Auto DS offers the first 30 days for just 99 cents on any plan',0.98195),(148,3,148,433610,437510,NULL,'This gives us a chance to test everything out and see how well it works',0.98195),(149,3,149,437510,442090,NULL,'In my opinion the basic plan doesn\'t have enough features to make this truly passive',0.98195),(150,3,150,442090,444670,NULL,'But we don\'t need the advanced plan yet either',0.98195),(151,3,151,444670,447990,NULL,'The starter 500 plan looks perfect for what we need',0.98195),(152,3,152,447990,451990,NULL,'So I\'m selecting start now for 99 cents',0.98195),(153,3,153,451990,454370,NULL,'There are a few different payment methods available',0.97579),(154,3,154,454370,458430,NULL,'I\'m going to go with PayPal as I always use it',0.97579),(155,3,155,458430,460170,NULL,'Right so there we go',0.97579),(156,3,156,460170,463490,NULL,'All sorted and just like that',0.97579),(157,3,157,463490,466110,NULL,'That\'s my $1 budget officially spent',0.97579),(158,3,158,466110,469090,NULL,'Hopefully there\'s nothing else left to pay for while setting up this store',0.97579),(159,3,159,469090,471710,NULL,'Because at this point I\'ve only got one cent left',0.97579),(160,3,160,471710,474310,NULL,'Now it\'s finally time to publish our store',0.97579),(161,3,161,474310,477050,NULL,'I\'m actually quite excited to see everything come together',0.97579),(162,3,162,477050,480690,NULL,'The last thing we need to do here is to click access Shopify',0.97579),(163,3,163,480690,485350,NULL,'And then uncheck the box that says restrict access to visitors with a password',0.97792),(164,3,164,485350,490690,NULL,'Now that\'s done I\'m going to press continue and boom',0.97792),(165,3,165,490690,493890,NULL,'Our store is officially live with winning products',0.97792),(166,3,166,493890,495830,NULL,'Now that our Shopify store is live',0.97792),(167,3,167,495830,502370,NULL,'The next thing on my list is to take a proper look and make any tweaks we might need before sending customers over there',0.97792),(168,3,168,502370,505670,NULL,'This actually looks a lot better than I thought it would',0.97792),(169,3,169,505670,507310,NULL,'Our two banners were in place',0.97350),(170,3,170,507310,511790,NULL,'And the AI has set up buttons that leads straight to the new product arrivals page',0.97350),(171,3,171,511790,515070,NULL,'Which should make it easy for customers to get around the site',0.97350),(172,3,172,515070,519210,NULL,'Down here are some of the winning products that auto DS has added for us',0.97350),(173,3,173,519210,522770,NULL,'First we have what looks like some kind of breathing trainer',0.97350),(174,3,174,522770,525850,NULL,'Actually I have seen my son use one of these before',0.97350),(175,3,175,525850,531430,NULL,'It works kind of like high altitude training by limiting the amount of oxygen you can take in',0.97350),(176,3,176,531430,533630,NULL,'I think the idea is that when you\'re in a competition',0.97350),(177,3,177,533630,536270,NULL,'Your body can carry more oxygen in your blood',0.97771),(178,3,178,536270,539150,NULL,'Which should make you perform better to be honest',0.97771),(179,3,179,539150,542010,NULL,'The more I\'m talking about it the more I want one for myself',0.97771),(180,3,180,542010,544510,NULL,'So I think this will sell really really well',0.97771),(181,3,181,544510,546890,NULL,'Next we\'ve got bad clips for your golf club',0.97771),(182,3,182,546890,549310,NULL,'Now I\'d personally use these all the time',0.97771),(183,3,183,549310,552070,NULL,'Because I stopped my clubs rattling together and getting damaged',0.97771),(184,3,184,552070,554670,NULL,'And if you\'ve ever had to replace a carb and shaft',0.97771),(185,3,185,554670,556830,NULL,'You know how expensive that can be',0.97771),(186,3,186,556830,559350,NULL,'Then we have the classic resistance band',0.97771),(187,3,187,559930,562150,NULL,'Which I\'ve mentioned is always a good seller',0.96975),(188,3,188,562150,564530,NULL,'And a warm jogging hat to round things off',0.96975),(189,3,189,564530,566970,NULL,'As it\'s getting a look bit chilly this time of year',0.96975),(190,3,190,566970,570530,NULL,'So honestly I\'m pretty impressed with the items it\'s picked',0.96975),(191,3,191,570530,574610,NULL,'But if we did want to pick more then it\'s pretty simple to do that too',0.96975),(192,3,192,574610,576830,NULL,'I just have to head over to auto DS',0.96975),(193,3,193,576830,580670,NULL,'Click Marketplace and then trending products',0.96975),(194,3,194,581210,586390,NULL,'Now this brings up a page with all the products that are selling very very well',0.96975),(195,3,195,586390,590550,NULL,'And we could pick any of these even if they don\'t necessarily fit with our niche',0.98386),(196,3,196,590550,594350,NULL,'To be honest though, it\'s probably not a good idea to be too random with it',0.98386),(197,3,197,594350,597150,NULL,'As your customers need to know what your store is about',0.98386),(198,3,198,597150,600830,NULL,'So I\'m going to click on this filter for sports and fitness',0.98386),(199,3,199,600830,604790,NULL,'And it pulls up some products that would fit really well into our store',0.98386),(200,3,200,604790,607010,NULL,'Now if I wanted to add one of these',0.98386),(201,3,201,607010,609530,NULL,'Then all I\'d have to do is click Import Draft',0.98386),(202,3,202,609530,612230,NULL,'And then wait for the import of the product',0.98386),(203,3,203,612230,618030,NULL,'Then it gives me the option to adjust all the information and photos before publishing it onto the store',0.98054),(204,3,204,618030,620410,NULL,'Now I\'m pretty impressed so far',0.98054),(205,3,205,620410,624470,NULL,'But let\'s dive a bit deeper and check out what our product page looks like',0.98054),(206,3,206,624470,627370,NULL,'And see if we can spot any mistakes we need to fix',0.98054),(207,3,207,627370,629410,NULL,'Let\'s click on the golf club clips',0.98054),(208,3,208,629410,632650,NULL,'Now there is a decent selection of product photos',0.98054),(209,3,209,632650,635690,NULL,'And to be fair, they do look quite professional',0.98054),(210,3,210,635690,638670,NULL,'There\'s also quite a wide range of different shots',0.98054),(211,3,211,638670,643990,NULL,'Which is important because when I buy something I always like to look at a few different photos',0.96991),(212,3,212,643990,649130,NULL,'According to auto DS, these golf clips cost me $6.84',0.96991),(213,3,213,649630,654470,NULL,'And dropship has normally sell their items for two to two and a half times their cost',0.96991),(214,3,214,654470,658390,NULL,'So I should be able to sell these for at least $13.68',0.96991),(215,3,215,658390,662990,NULL,'Which will give us $6.84 profit per sell',0.96991),(216,3,216,662990,665630,NULL,'Not taking into account any marketing costs',0.96991),(217,3,217,665630,668830,NULL,'Now I\'ll be honest, that\'s not a crazy amount of money',0.97960),(218,3,218,668830,672590,NULL,'But when you sell it at scale, it could definitely start to add up',0.97960),(219,3,219,672590,675830,NULL,'Plus, if I think these clips could sell for more than $13',0.97960),(220,3,220,675830,679190,NULL,'I can always bump up the price manually and see how it goes',0.97960),(221,3,221,679190,684390,NULL,'Once more detail I really like on here is the little animation on the PayPal button',0.97960),(222,3,222,684390,688670,NULL,'Now I\'ve always found that having PayPal payments available on my website',0.97960),(223,3,223,688670,691890,NULL,'adds a bit more trust and often improves sales',0.97960),(224,3,224,691890,694950,NULL,'The AI has it even written the product subscriptions for us',0.96736),(225,3,225,694950,697270,NULL,'And throwing in some emojis aren\'t a myth',0.96736),(226,3,226,697270,701710,NULL,'That is handy and saves a lot of time which I am a bit short of right now',0.96736),(227,3,227,701710,706130,NULL,'It\'s also included related product suggestions at the bottom of each page',0.96736),(228,3,228,706130,707790,NULL,'Which could help with up selling',0.96736),(229,3,229,707790,713110,NULL,'I admit, it\'s fairly basic but I found that basic websites often perform better',0.96736),(230,3,230,713110,716270,NULL,'This footer is actually a bit of a surprise, huh?',0.96736),(231,3,231,716330,719430,NULL,'I wasn\'t expecting much here because let\'s be honest',0.96736),(232,3,232,719430,723710,NULL,'Footers are usually an afterthought but the AI has done a decent job with it',0.97571),(233,3,233,723710,729150,NULL,'All the important pages are already set up like the shipping policies and terms of conditions',0.97571),(234,3,234,729150,732250,NULL,'These little details might not seem like a big deal',0.97571),(235,3,235,732250,734970,NULL,'But they do make the store look a lot more professional',0.97571),(236,3,236,734970,739390,NULL,'Now let me click into the terms and conditions page and take a look',0.97571),(237,3,237,739390,742130,NULL,'Yep, most of the heavy lift ins already been done',0.97571),(238,3,238,742130,747770,NULL,'All I need to do is drop in a store name, R location and some contact details to finish off',0.97571),(239,3,239,747770,751470,NULL,'Now the only thing letting the store down right now is the domain name',0.97949),(240,3,240,751470,756430,NULL,'It\'s just a random jumble of characters and honestly it doesn\'t scream professional',0.97949),(241,3,241,756430,761310,NULL,'A good domain name is so important because it\'s the first thing customers see',0.97949),(242,3,242,761310,765510,NULL,'So I\'m going to head back to build your store AI to sort that out',0.97949),(243,3,243,765510,769030,NULL,'I\'m going to set up a dot store domain instead of a dot com',0.97949),(244,3,244,769030,771850,NULL,'Because it\'s specifically designed for online stores',0.97949),(245,3,245,771850,775290,NULL,'There has actually been studies that show websites with a dot store domain',0.97949),(246,3,246,775830,779550,NULL,'87% more traffic a rate two times higher on google',0.96524),(247,3,247,779550,783610,NULL,'So using a domain like this should actually help us sell more',0.96524),(248,3,248,783610,786230,NULL,'When you think about it, this makes sense',0.96524),(249,3,249,786230,788310,NULL,'Because when someone sees a dot store domain',0.96524),(250,3,250,788310,791170,NULL,'They know right away they\'re visiting a shop',0.96524),(251,3,251,791170,794470,NULL,'Luckily we can get a dot store domain for free',0.96524),(252,3,252,794470,796990,NULL,'As we\'re using the build your store AI tool',0.96524),(253,3,253,796990,801370,NULL,'However if you aren\'t using this then you can also buy one from sites like GoDaddy',0.96524),(254,3,254,801370,802370,NULL,'And Nametree',0.96524),(255,3,255,802370,804270,NULL,'Let\'s go with something simple like',0.96524),(256,3,256,805570,808770,NULL,'Tilbury fitness because let\'s face it',0.98230),(257,3,257,808770,813170,NULL,'I have the body of a group god and obviously everyone wants to look like me',0.98230),(258,3,258,813170,816090,NULL,'Now I\'ve got to link the domain name to the store',0.98230),(259,3,259,816090,821170,NULL,'So I\'m going to press connect now and enter the new domain name here',0.98230),(260,3,260,821170,825450,NULL,'Now it will take a few moments to verify and then we\'re ready to go',0.98230),(261,3,261,825450,827050,NULL,'Before we officially start selling',0.98230),(262,3,262,827050,830870,NULL,'I\'m going to spend my last bit of time left on the clock to tweak the website',0.98230),(263,3,263,830870,835030,NULL,'Stuff like filling in the footer details, linking some social media accounts',0.96980),(264,3,264,835030,837690,NULL,'And making sure everything looks polished',0.96980),(265,3,265,839030,842310,NULL,'There we go all done and just in time',0.96980),(266,3,266,842310,848250,NULL,'Now it\'s time to move on to the exciting part promoting the store and getting those first sales in',0.96980),(267,3,267,849450,854570,NULL,'Okay, so it\'s a couple of days later now as I needed some time to order a couple of the products',0.96980),(268,3,268,854570,857910,NULL,'The next thing on my list is to advertise our store',0.96980),(269,3,269,857910,859870,NULL,'So to get some eyeballs on our store',0.97888),(270,3,270,859870,862130,NULL,'I\'ve decided to work with some influencers',0.97888),(271,3,271,862130,866650,NULL,'Now Jim shark has proved this strategy works very well in the fitness niche',0.97888),(272,3,272,866650,870950,NULL,'And it\'s great because I\'ll get a positive endorsement from a trusted figure',0.97888),(273,3,273,870950,872730,NULL,'And traffic to my store',0.97888),(274,3,274,872730,875690,NULL,'So it\'s essentially killing two birds with one stone',0.97888),(275,3,275,875690,880230,NULL,'But don\'t worry, I\'m not going to be spending thousands of dollars working with huge influencers',0.97888),(276,3,276,880230,882530,NULL,'I\'ve got a much better plan',0.97888),(277,3,277,882530,885350,NULL,'I\'m going to use micro influencers',0.97888),(278,3,278,885350,889830,NULL,'These are accounts with anywhere from 10 to 50,000 followers',0.96786),(279,3,279,889830,894970,NULL,'Whereas macro influencers are accounts with 500,000 to a million followers',0.96786),(280,3,280,894970,899030,NULL,'So what does that make me then? Super macro? Look, that is terrible',0.96786),(281,3,281,900530,901210,NULL,'I\'m not',0.96786),(282,3,282,901210,903650,NULL,'I\'m not doing this just to save costs',0.96786),(283,3,283,903650,911570,NULL,'According to social bakers, micro influencers boast up to a 60% increase engagement rate compared to macro influencers',0.96786),(284,3,284,911570,916650,NULL,'Micro influencers also have a 20% plus higher conversion rate',0.97870),(285,3,285,916650,919410,NULL,'This can help brands boost their e-commerce sales',0.97870),(286,3,286,919410,921430,NULL,'That sounds perfect for what we need',0.97870),(287,3,287,921430,925030,NULL,'So I\'ve reached out to a couple of lads I know called the Grey\'s Brothers',0.97870),(288,3,288,925030,928090,NULL,'They\'ve been making short videos for a couple of years now',0.97870),(289,3,289,928090,931650,NULL,'And have around 14.5,000 followers on Instagram',0.97870),(290,3,290,931650,933790,NULL,'They do have more on other platforms',0.97870),(291,3,291,933790,935970,NULL,'But I\'m more interested in Instagram',0.97870),(292,3,292,935970,938390,NULL,'Because I want them to post a story with a link',0.97870),(293,3,293,938390,940950,NULL,'I could also get them to promote the other products',0.97870),(294,3,294,940950,944630,NULL,'But first, I want to test out if their audience will actually buy',0.97643),(295,3,295,944630,946810,NULL,'Before risking any more money',0.97643),(296,3,296,946810,950770,NULL,'And who knows, people might even explore the shop and buy other items',0.97643),(297,3,297,950770,952930,NULL,'Without me having to promote them directly',0.97643),(298,3,298,952930,954610,NULL,'I approved their script yesterday',0.97643),(299,3,299,954610,956690,NULL,'And they\'ve just sent me the final video',0.97643),(300,3,300,956690,960870,NULL,'But before we have a look, let\'s do a bit of quality check on the items I ordered',0.97643),(301,3,301,960870,963190,NULL,'This is the Breathing Trainer',0.97643),(302,3,302,963190,966090,NULL,'And it feels pretty damn good and built to last',0.97643),(303,3,303,966090,968790,NULL,'I think my son might even take it for himself',0.97643),(304,3,304,968790,972590,NULL,'But seriously, it\'s always good to know that the quality is good',0.96241),(305,3,305,972590,976250,NULL,'Because the last thing we want is unhappy customers want him refunds',0.96241),(306,3,306,976250,978860,NULL,'Okay, so we also have the hat',0.96241),(307,3,307,979230,981670,NULL,'Nice and woolly, that should keep nice and warm',0.96241),(308,3,308,981670,983850,NULL,'I like the fact it\'s got a peak on it',0.96241),(309,3,309,983850,986030,NULL,'Very stylish, can\'t be bad',0.96241),(310,3,310,986030,987610,NULL,'And the gold clips',0.96241),(311,3,311,988690,989660,NULL,'Do you know what?',0.96241),(312,3,312,990510,992890,NULL,'They are really good, they are better quality',0.96241),(313,3,313,992890,996390,NULL,'Because my one slip off and they\'ve got a lot more power behind them',0.96241),(314,3,314,996390,998710,NULL,'I think I\'ll be having those for myself',0.96321),(315,3,315,998710,1002190,NULL,'And then a resistance band, they\'re always popular',0.96321),(316,3,316,1002190,1005170,NULL,'So I think we should be on to a winner with those',0.96321),(317,3,317,1005170,1007050,NULL,'Right, let\'s take a look at the video',0.96321),(318,3,318,1007050,1008270,NULL,'What are you doing?',0.96321),(319,3,319,1008970,1011690,NULL,'I\'m just wearing my respirator, respirator',0.96321),(320,3,320,1011690,1013750,NULL,'You\'re in a gym, not a hospital mate',0.96321),(321,3,321,1013750,1015750,NULL,'But it\'s improving my cardio',0.96321),(322,3,322,1015750,1017010,NULL,'What are you on about?',0.96321),(323,3,323,1017170,1019350,NULL,'The Breathing Training Respirator restricts your breathing',0.96321),(324,3,324,1019350,1021150,NULL,'Which increases your red blood cell count',0.96321),(325,3,325,1021150,1022850,NULL,'Helping you improve your cardio',0.96321),(326,3,326,1022850,1024750,NULL,'By today using the link in the bio',0.96321),(327,3,327,1024750,1026990,NULL,'Well, that\'s definitely a bit wacky',0.96691),(328,3,328,1026990,1028690,NULL,'But that\'s part of the charm',0.96691),(329,3,329,1028690,1030550,NULL,'It\'s quick, attention grabbing',0.96691),(330,3,330,1030550,1032750,NULL,'And shows off the breathing trainer in action',0.96691),(331,3,331,1032750,1034650,NULL,'Which is exactly what we needed',0.96691),(332,3,332,1034650,1037270,NULL,'That high energy slightly off the wall style',0.96691),(333,3,333,1037270,1039450,NULL,'Works really well on Instagram stories',0.96691),(334,3,334,1039450,1042490,NULL,'Because it stores people from skipping and pulls them in',0.96691),(335,3,335,1042490,1044630,NULL,'Even though it\'s not the most traditional approach',0.96691),(336,3,336,1044630,1047410,NULL,'It fits the graze brother\'s audience perfectly',0.96691),(337,3,337,1047410,1049810,NULL,'Their followers love this kind of content',0.96691),(338,3,338,1049810,1052170,NULL,'And it feels so natural coming from them',0.96691),(339,3,339,1052170,1054070,NULL,'I\'m going to get them to put this story up',0.97076),(340,3,340,1054070,1055710,NULL,'With a link to the product page',0.97076),(341,3,341,1055710,1056970,NULL,'And check back tomorrow',0.97076),(342,3,342,1056970,1059310,NULL,'So, let\'s hope we make some cells',0.97076),(343,3,343,1060250,1062070,NULL,'So it\'s been 24 hours',0.97076),(344,3,344,1062070,1063850,NULL,'And I\'ve got some exciting news',0.97076),(345,3,345,1063850,1065510,NULL,'We\'ve made some cells',0.97076),(346,3,346,1065510,1067790,NULL,'Now, it doesn\'t seem like my approach',0.97076),(347,3,347,1067790,1069430,NULL,'We\'ve only promoting one product',0.97076),(348,3,348,1069430,1070150,NULL,'Really worked',0.97076),(349,3,349,1070150,1072190,NULL,'As people didn\'t buy anything else',0.97076),(350,3,350,1072190,1076230,NULL,'But as of today, we\'ve sold 12 of these breathing trainers',0.97076),(351,3,351,1076230,1078350,NULL,'Okay, two of those cells were technically me',0.97076),(352,3,352,1078350,1079670,NULL,'For testing of course',0.97076),(353,3,353,1079670,1081150,NULL,'But the other 10 were legit',0.97076),(354,3,354,1081150,1083130,NULL,'So not counting my two orders',0.97160),(355,3,355,1083130,1086950,NULL,'10 genuine purchases for 13 pounds of 42 pence',0.97160),(356,3,356,1086950,1090230,NULL,'Is 134 pounds and 20 pence',0.97160),(357,3,357,1090230,1094490,NULL,'And converted to US dollars is $170.85',0.97160),(358,3,358,1094490,1096990,NULL,'But of course, not all of that is profit',0.97160),(359,3,359,1096990,1101210,NULL,'The items cost me an average of $3.95 each',0.97160),(360,3,360,1101210,1105670,NULL,'So $39.50 went towards product costs and shipping',0.97160),(361,3,361,1105670,1108690,NULL,'As Auto DS shipped all the orders for us',0.97160),(362,3,362,1108690,1110390,NULL,'We didn\'t need to worry about anything',0.97160),(363,3,363,1110390,1113590,NULL,'After factoring another $50 I paid the graze brothers',0.96761),(364,3,364,1113590,1115790,NULL,'And the $1 Shopify fee',0.96761),(365,3,365,1115790,1118090,NULL,'After our three day trial ran out',0.96761),(366,3,366,1118090,1121570,NULL,'Our total cost came to $90.50',0.96761),(367,3,367,1122230,1126570,NULL,'That leaves us with a profit of $80.35',0.96761),(368,3,368,1126570,1130150,NULL,'Now, I know $80 might not sound life-changing',0.96761),(369,3,369,1130150,1132270,NULL,'But let\'s put this into perspective',0.96761),(370,3,370,1132270,1134690,NULL,'This was all done with minimal effort',0.96761),(371,3,371,1134690,1138910,NULL,'Using AI tools and a budget of just $1 to set everything up',0.96761),(372,3,372,1138910,1140590,NULL,'And $50 for marketing',0.97834),(373,3,373,1140590,1142950,NULL,'Now, imagine scaling this',0.97834),(374,3,374,1142950,1146070,NULL,'If we promoted 20 products and they kept ticking along',0.97834),(375,3,375,1146070,1147270,NULL,'Making regular sales',0.97834),(376,3,376,1147270,1152010,NULL,'This could easily turn into thousands of dollars in profit every month',0.97834),(377,3,377,1152010,1154490,NULL,'If you\'d like to see a follow-up video in the future',0.97834),(378,3,378,1154490,1156770,NULL,'Be sure to give this one a thumbs up',0.97834),(379,3,379,1156770,1158570,NULL,'Of course, before I post this',0.97834),(380,3,380,1158570,1160370,NULL,'I\'ll need to change the name of the store',0.97834),(381,3,381,1160370,1162630,NULL,'To make sure no one stumbles across the site',0.97834),(382,3,382,1162630,1163970,NULL,'And starts buying products',0.97834),(383,3,383,1163970,1166010,NULL,'As that wouldn\'t make it a fair test',0.97834),(384,3,384,1166010,1168750,NULL,'If you want to see more ideas for making passive income',0.97834),(385,3,385,1168750,1170710,NULL,'I\'ve got another video right up there',0.95798),(386,3,386,1170710,1172310,NULL,'But don\'t click on it just yet',0.95798),(387,3,387,1172310,1173590,NULL,'Make sure to subscribe',0.95798),(388,3,388,1173590,1174610,NULL,'If you want to grow your wealth',0.95798),(389,3,389,1174610,1175370,NULL,'Okay',0.95798),(390,3,390,1175370,1176310,NULL,'I\'ll see you over there',0.95798);
/*!40000 ALTER TABLE `transcript_segments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `transcript_words`
--

DROP TABLE IF EXISTS `transcript_words`;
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

--
-- Dumping data for table `transcript_words`
--

LOCK TABLES `transcript_words` WRITE;
/*!40000 ALTER TABLE `transcript_words` DISABLE KEYS */;
/*!40000 ALTER TABLE `transcript_words` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `transcripts`
--

DROP TABLE IF EXISTS `transcripts`;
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
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `transcripts`
--

LOCK TABLES `transcripts` WRITE;
/*!40000 ALTER TABLE `transcripts` DISABLE KEYS */;
INSERT INTO `transcripts` VALUES (1,1,'en','','2026-08-23 18:56:22.293'),(2,2,'en','','2026-08-23 19:04:14.954'),(3,3,'en','People are making thousands of dollars each month in passive income by dropshipping products from AI built Shopify stores I\'ve made millions of dollars with drugs I\'ve been in for more hundreds of thousands of dollars with air I\'ve come to Dallas a date sector from home Our dollars are day from this side hustle I\'ve been $600,000 this month or not Apparently anyone can do this from anywhere in the world But is this too good to be true? Well today I want to put it to the test by only using free tools to make a Shopify store And see how many products I can sell online But I\'m setting myself three rules Number one, I must use free AI tools And keep the total cost of the shop creation to under $1 Number two, I have to be able to do it all from my laptop And number three, I need to finish it in less than an hour Okay, start the timer Right, I\'ve got a list of steps to complete The first thing on my plan is to find a free AI tool to create our Shopify store Now, I\'ve done quite a lot of searching around And the best one I found is build your store It claims to be able to build a Shopify store for us Unless I sell other people\'s products without needing our own inventory Or doing any of the work ourselves The idea is when the store receives an order The product is shipped directly to the customer Which allows us to make a profit without any more work on our end If you want to follow along Feel free to head down to the description of the video and click the top link So I\'ve loaded up my agent Now I\'m going to click this button here that says Build my free store because that is actually what we want it to do Now they\'re asking for my full name which is of course Mark Tilbury And they want an email address And to pick a password Right, that\'s done And then just click next Now it\'s asking me to choose a niche You have six options here to choose from Fashion and apparel, pets, electronics and gadgets, home and garden Sports and fitness and finally an option for I\'m not sure, lots of people would just pick something they\'re interested in However, it\'s best to approach this with a business mind And think to yourself, what do you confidently know that has a large market? Honestly, all of these options are pretty good However, I\'m just going to go for sport and fitness Because my son is always a box-in or running or in the gym So I\'m pretty sure there\'s a big demand for these types of products Especially amongst younger people I\'ve even heard that Gen Z and now meeting people at running clubs Instead of nightclubs, very different from back in my day, that\'s for sure Right, that\'s the first one of my list The next thing on my list is to customize the store And make it appealing to our customers Now, there are six banners on here to choose from So let\'s go through them and find out what suits our store best The first one has a lot of different sporting items Which may seem good But if we don\'t end up selling those products It could confuse our customers So we\'ll skip that one Then there\'s this one with just a woman on our own While it\'s a nice design It doesn\'t really represent our entire audience And we want our store to appeal to both men and women So, using this logic, the bottom right one Also feels well A bit too female only So we\'re past on that So I have these remaining three I think the bottom left one works great And the middle right one pops really nicely with the sunset Which could help grab attention and create a positive first impression Remember the banners are the first thing our customers will see when they land on our store So it\'s important they reflect What we\'re about and what we\'re offering If you don\'t feel like any of these work for you Then don\'t worry because you can always change them later on Now that we\'ve chosen our banners Let\'s hit continue And move on to the next step To let the AI build our store We need to set up a free Shopify account So that\'s the next thing on my list The first thing I\'m going to do is click on access Shopify Which opens up in a new tab Now I\'m going to type in my email address And then hit start free trial Then I just need to pick a password And click create Shopify account Now as you can see Shopify is now asking us a few setup questions But since AI is going to handle most of the work for us We can just select I don\'t want help setting up to save us time Now it\'s asking us to choose a plan for when the free trial ends The basic plan looks good enough for what we\'re building As it\'s designed for solo entrepreneurs And it\'s also the most popular option So I\'m just going to go ahead and select that one Then I quickly add in my payment details So we\'re already when the trial ends But don\'t worry right now Because it\'s completely free And after the trial It\'s just one pound or one dollar per month for the first three months As we\'re not paying anything right now This doesn\'t count towards our one dollar budget I know we probably have to pay it before we get some sales in But technically I haven\'t paid it yet So I think you can let me off with this one Once that\'s all set up Shopify takes us to this dashboard for our new store Where we can manage everything Now it does look pretty confusing But that\'s fine As we won\'t have too much to do in here ourselves Because soon the AI will be taken control That sounded pretty scary I hope this AI stuff doesn\'t lead us into a terminator situation Now we need to install the build your store app This might seem like it\'s getting a bit confusing But after this it gets a whole lot easier So I\'m going to click access Shopify again Which opens another tab On this page I\'m going to click the install button To add the app to our Shopify account With this done I can click create my custom store Now we just need to give the AI a bit of time to work It\'s magic and build a store website for us in the background Which account the results later to see what it\'s created But for now let\'s keep things moving and jump onto the next step Right the next thing on my list is to find some winning products for our store This is so important because the right products can make or break the store They attract customers, drive sales and ultimately set us apart from our competition To make this as easy and efficient as possible We\'re going to register for Auto DS This tool does the heavy lifting for us by selecting products that are proven to sell It also takes care of pricing, uploading professional photos And once we start making sales it will also ship the products directly to our customers I\'m going to go back to the build your store website and select register to Auto DS This gives us the option to either sign up with a Google account Or to enter your details manually Just make sure that you use the same email address you use for Shopify and build your store To keep everything linked Okay, so now it\'s asking me where will we be selling? So of course I\'m choosing Shopify Now we need to pick the right plan Auto DS offers the first 30 days for just 99 cents on any plan This gives us a chance to test everything out and see how well it works In my opinion the basic plan doesn\'t have enough features to make this truly passive But we don\'t need the advanced plan yet either The starter 500 plan looks perfect for what we need So I\'m selecting start now for 99 cents There are a few different payment methods available I\'m going to go with PayPal as I always use it Right so there we go All sorted and just like that That\'s my $1 budget officially spent Hopefully there\'s nothing else left to pay for while setting up this store Because at this point I\'ve only got one cent left Now it\'s finally time to publish our store I\'m actually quite excited to see everything come together The last thing we need to do here is to click access Shopify And then uncheck the box that says restrict access to visitors with a password Now that\'s done I\'m going to press continue and boom Our store is officially live with winning products Now that our Shopify store is live The next thing on my list is to take a proper look and make any tweaks we might need before sending customers over there This actually looks a lot better than I thought it would Our two banners were in place And the AI has set up buttons that leads straight to the new product arrivals page Which should make it easy for customers to get around the site Down here are some of the winning products that auto DS has added for us First we have what looks like some kind of breathing trainer Actually I have seen my son use one of these before It works kind of like high altitude training by limiting the amount of oxygen you can take in I think the idea is that when you\'re in a competition Your body can carry more oxygen in your blood Which should make you perform better to be honest The more I\'m talking about it the more I want one for myself So I think this will sell really really well Next we\'ve got bad clips for your golf club Now I\'d personally use these all the time Because I stopped my clubs rattling together and getting damaged And if you\'ve ever had to replace a carb and shaft You know how expensive that can be Then we have the classic resistance band Which I\'ve mentioned is always a good seller And a warm jogging hat to round things off As it\'s getting a look bit chilly this time of year So honestly I\'m pretty impressed with the items it\'s picked But if we did want to pick more then it\'s pretty simple to do that too I just have to head over to auto DS Click Marketplace and then trending products Now this brings up a page with all the products that are selling very very well And we could pick any of these even if they don\'t necessarily fit with our niche To be honest though, it\'s probably not a good idea to be too random with it As your customers need to know what your store is about So I\'m going to click on this filter for sports and fitness And it pulls up some products that would fit really well into our store Now if I wanted to add one of these Then all I\'d have to do is click Import Draft And then wait for the import of the product Then it gives me the option to adjust all the information and photos before publishing it onto the store Now I\'m pretty impressed so far But let\'s dive a bit deeper and check out what our product page looks like And see if we can spot any mistakes we need to fix Let\'s click on the golf club clips Now there is a decent selection of product photos And to be fair, they do look quite professional There\'s also quite a wide range of different shots Which is important because when I buy something I always like to look at a few different photos According to auto DS, these golf clips cost me $6.84 And dropship has normally sell their items for two to two and a half times their cost So I should be able to sell these for at least $13.68 Which will give us $6.84 profit per sell Not taking into account any marketing costs Now I\'ll be honest, that\'s not a crazy amount of money But when you sell it at scale, it could definitely start to add up Plus, if I think these clips could sell for more than $13 I can always bump up the price manually and see how it goes Once more detail I really like on here is the little animation on the PayPal button Now I\'ve always found that having PayPal payments available on my website adds a bit more trust and often improves sales The AI has it even written the product subscriptions for us And throwing in some emojis aren\'t a myth That is handy and saves a lot of time which I am a bit short of right now It\'s also included related product suggestions at the bottom of each page Which could help with up selling I admit, it\'s fairly basic but I found that basic websites often perform better This footer is actually a bit of a surprise, huh? I wasn\'t expecting much here because let\'s be honest Footers are usually an afterthought but the AI has done a decent job with it All the important pages are already set up like the shipping policies and terms of conditions These little details might not seem like a big deal But they do make the store look a lot more professional Now let me click into the terms and conditions page and take a look Yep, most of the heavy lift ins already been done All I need to do is drop in a store name, R location and some contact details to finish off Now the only thing letting the store down right now is the domain name It\'s just a random jumble of characters and honestly it doesn\'t scream professional A good domain name is so important because it\'s the first thing customers see So I\'m going to head back to build your store AI to sort that out I\'m going to set up a dot store domain instead of a dot com Because it\'s specifically designed for online stores There has actually been studies that show websites with a dot store domain 87% more traffic a rate two times higher on google So using a domain like this should actually help us sell more When you think about it, this makes sense Because when someone sees a dot store domain They know right away they\'re visiting a shop Luckily we can get a dot store domain for free As we\'re using the build your store AI tool However if you aren\'t using this then you can also buy one from sites like GoDaddy And Nametree Let\'s go with something simple like Tilbury fitness because let\'s face it I have the body of a group god and obviously everyone wants to look like me Now I\'ve got to link the domain name to the store So I\'m going to press connect now and enter the new domain name here Now it will take a few moments to verify and then we\'re ready to go Before we officially start selling I\'m going to spend my last bit of time left on the clock to tweak the website Stuff like filling in the footer details, linking some social media accounts And making sure everything looks polished There we go all done and just in time Now it\'s time to move on to the exciting part promoting the store and getting those first sales in Okay, so it\'s a couple of days later now as I needed some time to order a couple of the products The next thing on my list is to advertise our store So to get some eyeballs on our store I\'ve decided to work with some influencers Now Jim shark has proved this strategy works very well in the fitness niche And it\'s great because I\'ll get a positive endorsement from a trusted figure And traffic to my store So it\'s essentially killing two birds with one stone But don\'t worry, I\'m not going to be spending thousands of dollars working with huge influencers I\'ve got a much better plan I\'m going to use micro influencers These are accounts with anywhere from 10 to 50,000 followers Whereas macro influencers are accounts with 500,000 to a million followers So what does that make me then? Super macro? Look, that is terrible I\'m not I\'m not doing this just to save costs According to social bakers, micro influencers boast up to a 60% increase engagement rate compared to macro influencers Micro influencers also have a 20% plus higher conversion rate This can help brands boost their e-commerce sales That sounds perfect for what we need So I\'ve reached out to a couple of lads I know called the Grey\'s Brothers They\'ve been making short videos for a couple of years now And have around 14.5,000 followers on Instagram They do have more on other platforms But I\'m more interested in Instagram Because I want them to post a story with a link I could also get them to promote the other products But first, I want to test out if their audience will actually buy Before risking any more money And who knows, people might even explore the shop and buy other items Without me having to promote them directly I approved their script yesterday And they\'ve just sent me the final video But before we have a look, let\'s do a bit of quality check on the items I ordered This is the Breathing Trainer And it feels pretty damn good and built to last I think my son might even take it for himself But seriously, it\'s always good to know that the quality is good Because the last thing we want is unhappy customers want him refunds Okay, so we also have the hat Nice and woolly, that should keep nice and warm I like the fact it\'s got a peak on it Very stylish, can\'t be bad And the gold clips Do you know what? They are really good, they are better quality Because my one slip off and they\'ve got a lot more power behind them I think I\'ll be having those for myself And then a resistance band, they\'re always popular So I think we should be on to a winner with those Right, let\'s take a look at the video What are you doing? I\'m just wearing my respirator, respirator You\'re in a gym, not a hospital mate But it\'s improving my cardio What are you on about? The Breathing Training Respirator restricts your breathing Which increases your red blood cell count Helping you improve your cardio By today using the link in the bio Well, that\'s definitely a bit wacky But that\'s part of the charm It\'s quick, attention grabbing And shows off the breathing trainer in action Which is exactly what we needed That high energy slightly off the wall style Works really well on Instagram stories Because it stores people from skipping and pulls them in Even though it\'s not the most traditional approach It fits the graze brother\'s audience perfectly Their followers love this kind of content And it feels so natural coming from them I\'m going to get them to put this story up With a link to the product page And check back tomorrow So, let\'s hope we make some cells So it\'s been 24 hours And I\'ve got some exciting news We\'ve made some cells Now, it doesn\'t seem like my approach We\'ve only promoting one product Really worked As people didn\'t buy anything else But as of today, we\'ve sold 12 of these breathing trainers Okay, two of those cells were technically me For testing of course But the other 10 were legit So not counting my two orders 10 genuine purchases for 13 pounds of 42 pence Is 134 pounds and 20 pence And converted to US dollars is $170.85 But of course, not all of that is profit The items cost me an average of $3.95 each So $39.50 went towards product costs and shipping As Auto DS shipped all the orders for us We didn\'t need to worry about anything After factoring another $50 I paid the graze brothers And the $1 Shopify fee After our three day trial ran out Our total cost came to $90.50 That leaves us with a profit of $80.35 Now, I know $80 might not sound life-changing But let\'s put this into perspective This was all done with minimal effort Using AI tools and a budget of just $1 to set everything up And $50 for marketing Now, imagine scaling this If we promoted 20 products and they kept ticking along Making regular sales This could easily turn into thousands of dollars in profit every month If you\'d like to see a follow-up video in the future Be sure to give this one a thumbs up Of course, before I post this I\'ll need to change the name of the store To make sure no one stumbles across the site And starts buying products As that wouldn\'t make it a fair test If you want to see more ideas for making passive income I\'ve got another video right up there But don\'t click on it just yet Make sure to subscribe If you want to grow your wealth Okay I\'ll see you over there','2026-08-23 19:10:14.005'),(4,6,'en','','2026-08-23 15:16:45.894'),(5,9,'en','','2026-08-23 15:22:57.087'),(6,12,'en','','2026-08-23 15:23:41.618'),(7,16,'en','','2026-08-23 15:24:21.165'),(8,20,'en','','2026-08-23 15:55:47.209'),(9,24,'en','','2026-08-23 15:56:39.730'),(10,28,'en','','2026-08-23 15:57:10.904'),(11,32,'en','','2026-08-23 15:57:40.215'),(12,36,'en','','2026-08-23 17:41:07.705'),(13,39,'en','','2026-08-23 17:41:44.991'),(14,42,'en','','2026-08-23 17:43:54.604'),(15,45,'en','','2026-08-23 17:44:25.287'),(16,48,'en','','2026-08-23 17:45:28.429'),(17,52,'en','','2026-08-23 17:46:02.193'),(18,56,'en','','2026-08-23 17:56:24.531'),(19,59,'en','','2026-08-23 17:56:46.831'),(20,62,'en','','2026-08-23 18:32:09.986'),(21,65,'en','','2026-08-23 18:32:16.800'),(22,70,'en','','2026-08-23 18:32:55.778'),(23,73,'en','','2026-08-23 18:41:13.652'),(24,76,'en','','2026-08-23 18:41:18.114');
/*!40000 ALTER TABLE `transcripts` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `upload_requests`
--

DROP TABLE IF EXISTS `upload_requests`;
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
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `upload_requests`
--

LOCK TABLES `upload_requests` WRITE;
/*!40000 ALTER TABLE `upload_requests` DISABLE KEYS */;
INSERT INTO `upload_requests` VALUES (1,52,43,'invalid-upload-1787509609403',37,NULL,NULL,NULL,'failed','unsupported_media','2026-08-23 18:26:50.202','2026-08-23 18:26:50.267'),(2,52,43,'upload-a-1787509609403',37,37,42,84,'completed',NULL,'2026-08-23 18:26:50.364','2026-08-23 18:26:51.578'),(3,52,43,'upload-b-1787509609403',37,37,43,85,'completed',NULL,'2026-08-23 18:26:51.614','2026-08-23 18:26:51.699'),(4,52,43,'upload-c-1787509609403',37,37,44,86,'completed',NULL,'2026-08-23 18:26:51.750','2026-08-23 18:26:51.882'),(5,52,43,'legacy-single-1787509609403',NULL,38,45,87,'completed',NULL,'2026-08-23 18:26:52.892','2026-08-23 18:26:53.003'),(6,54,45,'concurrent-upload-1787509769591',39,39,46,88,'completed',NULL,'2026-08-23 18:29:30.324','2026-08-23 18:29:30.415'),(7,55,46,'concurrent-upload-1787509795006',40,40,47,89,'completed',NULL,'2026-08-23 18:29:55.687','2026-08-23 18:29:56.396'),(9,55,46,'race-b-1787509795006',40,40,48,90,'completed',NULL,'2026-08-23 18:29:56.521','2026-08-23 18:29:56.643'),(10,55,46,'race-c-1787509795006',40,40,49,91,'completed',NULL,'2026-08-23 18:29:56.711','2026-08-23 18:29:56.857'),(11,56,47,'ba0733911ab8257d520eb29c329326de',NULL,42,50,95,'completed',NULL,'2026-08-23 18:32:51.727','2026-08-23 18:32:51.834'),(12,56,47,'7911426fa7dd82bda1880f9a70b02136',42,42,51,96,'completed',NULL,'2026-08-23 18:32:51.872','2026-08-23 18:32:51.948'),(13,56,47,'1a559c5f31614c25688fcf10fdf322d7',42,42,52,97,'completed',NULL,'2026-08-23 18:32:52.032','2026-08-23 18:32:52.180'),(14,56,47,'0685062b8dc4caef6ea247f3db3266b9',NULL,43,53,99,'completed',NULL,'2026-08-23 18:32:57.205','2026-08-23 18:32:57.294'),(15,58,49,'invalid-upload-1787509982494',44,NULL,NULL,NULL,'failed','unsupported_media','2026-08-23 18:33:03.037','2026-08-23 18:33:03.067'),(16,58,49,'upload-a-1787509982494',44,44,54,100,'completed',NULL,'2026-08-23 18:33:03.115','2026-08-23 18:33:03.204'),(17,58,49,'upload-b-1787509982494',44,44,55,101,'completed',NULL,'2026-08-23 18:33:03.240','2026-08-23 18:33:03.335'),(18,58,49,'upload-c-1787509982494',44,44,56,102,'completed',NULL,'2026-08-23 18:33:03.390','2026-08-23 18:33:03.519'),(19,58,49,'legacy-single-1787509982494',NULL,45,57,103,'completed',NULL,'2026-08-23 18:33:04.203','2026-08-23 18:33:04.283');
/*!40000 ALTER TABLE `upload_requests` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_preferences`
--

DROP TABLE IF EXISTS `user_preferences`;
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

--
-- Dumping data for table `user_preferences`
--

LOCK TABLES `user_preferences` WRITE;
/*!40000 ALTER TABLE `user_preferences` DISABLE KEYS */;
INSERT INTO `user_preferences` VALUES (1,1,1,NULL,1,'{\"target_ms\":15000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 14:18:22.604','2026-08-23 14:58:59.707'),(2,1,1,NULL,2,'{\"target_ms\":2000,\"polarity\":\"positive\"}',0.51000,'2026-08-23 14:58:59.717','2026-08-23 14:59:00.608'),(3,1,1,NULL,3,'{\"target_ms\":2000,\"polarity\":\"negative\"}',0.59000,'2026-08-23 14:59:00.613',NULL),(4,8,1,NULL,4,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 15:23:44.116','2026-08-23 15:23:44.197'),(5,12,1,NULL,6,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 15:24:23.404','2026-08-23 15:24:23.473'),(6,16,1,NULL,8,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 15:55:48.846','2026-08-23 15:55:48.952'),(7,20,1,NULL,10,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 15:56:42.198','2026-08-23 15:56:42.348'),(8,24,1,NULL,12,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 15:57:13.675','2026-08-23 15:57:13.784'),(9,28,1,NULL,14,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 15:57:42.071','2026-08-23 15:57:42.141'),(10,40,1,NULL,16,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 17:45:31.615','2026-08-23 17:45:31.685'),(11,44,1,NULL,18,'{\"target_ms\":4000,\"polarity\":\"positive\"}',0.43000,'2026-08-23 17:46:03.986','2026-08-23 17:46:04.056');
/*!40000 ALTER TABLE `user_preferences` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_sessions`
--

DROP TABLE IF EXISTS `user_sessions`;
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

--
-- Dumping data for table `user_sessions`
--

LOCK TABLES `user_sessions` WRITE;
/*!40000 ALTER TABLE `user_sessions` DISABLE KEYS */;
INSERT INTO `user_sessions` VALUES ('00406fcc0e52e111fea73dab75179c1faac2296296a27a9f61814cc6d4007110',52,'2026-09-22 18:26:49.815','2026-08-23 18:26:53.032','2026-08-23 18:26:49.815'),('012a79aef114e79d58314daf93980da88c8ed00ad10c977b970a32b104cf7df3',48,'2026-09-22 17:56:19.250','2026-08-23 17:56:27.370','2026-08-23 17:56:19.250'),('03a14b829df50106976caa17bb34167ed694aa6da35c43d9680eb47a557a2ce2',22,'2026-09-22 15:56:34.946','2026-08-23 15:56:42.800','2026-08-23 15:56:34.946'),('06c0f3f7dc9c7b2224ffadc8b2b5be394ac0c3bf5ce1626bb10895c3c4d7e043',58,'2026-09-22 18:33:02.723','2026-08-23 18:33:04.322','2026-08-23 18:33:02.723'),('0ac7fce876accad989f82ff855b1d4decd8b53d093c05b0215a445a800aa0b2f',13,'2026-09-22 15:24:18.888','2026-08-23 15:24:23.675','2026-08-23 15:24:18.888'),('0bc43318be77ecd078859706accd659f255ff65a383af28c2336b8e9eb9d61df',38,'2026-09-22 17:44:20.572','2026-08-23 17:44:27.330','2026-08-23 17:44:20.572'),('0cb6cfa41059aa9bcbfd32f95a88b3a3291331074585c364d8a8f4c2242104ac',30,'2026-09-22 15:57:35.499','2026-08-23 15:57:42.433','2026-08-23 15:57:35.499'),('0ccb5c2ed3f5c807a93a25d351947d5777afe2f05f238713c3763bfb8e783a4c',42,'2026-09-22 17:45:23.662','2026-08-23 17:45:31.988','2026-08-23 17:45:23.662'),('106f47970321405afd89f11f1ebe397817707e2b8101425f80ccb5e29e78d614',9,'2026-09-22 15:23:38.939','2026-08-23 15:23:44.505','2026-08-23 15:23:38.939'),('15d7c92716bc83b1901418a570571002e5d3bc9c4dc320216ca99176412efc49',26,'2026-09-22 15:57:05.577','2026-08-23 15:57:14.096','2026-08-23 15:57:05.577'),('19977187c9b7fe65aadda7ac7f0222d75565463dec1a77e05796d896ac40245b',34,'2026-09-22 17:41:41.024','2026-08-23 17:41:42.941','2026-08-23 17:41:41.024'),('1c5fecdc8154f5e3c68e7923a5c8f4755ef0e34005c3f810a6b0f11735e7b20d',39,'2026-09-22 17:44:20.678','2026-08-23 17:44:21.318','2026-08-23 17:44:20.678'),('1e4b8c4a5285a011b4376e48d89aac15da929db1cd2f78f09dcc63124bf33be8',6,'2026-09-22 15:22:54.626','2026-08-23 15:22:59.539','2026-08-23 15:22:54.626'),('2c820b0f6e03f1914182cfa10a78afde3ac4b21aceff1c03a7ae242f4a7d18bd',24,'2026-09-22 15:57:05.383','2026-08-23 15:57:14.298','2026-08-23 15:57:05.383'),('2dc5fb52266145bb182d3f0cdf664c20083d9a21bde0f7a286c7c8cb57d11184',51,'2026-09-22 17:56:43.575','2026-08-23 17:56:44.237','2026-08-23 17:56:43.575'),('332168c4cb8d2ac1a81927feaef39b6529eea1605a3ff3d8287c85bf0549ffbc',20,'2026-09-22 15:56:34.745','2026-08-23 15:56:43.075','2026-08-23 15:56:34.745'),('33d1ba47c1191410a4a77fa14a7b99379e07e44f7b106290fdfcab66479677e2',1,'2026-09-22 14:07:48.032','2026-08-23 14:07:48.069','2026-08-23 14:07:48.032'),('399ff649350cc736985e38068de659597617648a2a9e9b6e364f5611898592e7',1,'2026-09-22 14:06:56.317','2026-08-23 14:06:56.352','2026-08-23 14:06:56.317'),('3a32a3e68b8de47ec832e4c362a57b259b669eeeccbbec216910e594c5d933a2',1,'2026-09-22 14:22:24.274','2026-08-23 14:22:24.504','2026-08-23 14:22:24.274'),('3c6df48d8ab460a0d0322ea7bd01dc32992972b446462861d83df29b81c1faba',28,'2026-09-22 15:57:35.335','2026-08-23 15:57:44.806','2026-08-23 15:57:35.335'),('4100a4db037a5291834c12fd39e522418859a6acc9c8b2ae9e5dcb26a755f2a2',1,'2026-09-22 14:05:51.284','2026-08-23 14:05:51.667','2026-08-23 14:05:51.284'),('4764196fab6a4db25491f365679ac370e823bdf560c885d775fe250d22865650',44,'2026-09-22 17:45:57.325','2026-08-23 17:46:06.883','2026-08-23 17:45:57.325'),('488d1449af1834bcbffa3f36c8bf7bd6a707e86e9c607f8b03f84efbc74e084e',8,'2026-09-22 15:23:38.848','2026-08-23 15:23:44.728','2026-08-23 15:23:38.848'),('4e1020b5b23ab6ab8a8501e695fd4da937fba46d6baf4528d655d51a8373fc50',59,'2026-09-22 18:33:02.868','2026-08-23 18:33:04.104','2026-08-23 18:33:02.868'),('4e9fcffd4f2d656c2632a630e8a90862c9c942f29dc26124b56aafd3413dffb4',1,'2026-09-22 14:18:22.456','2026-08-23 14:18:22.650','2026-08-23 14:18:22.456'),('5abf25c8d9a983cf50675572e7ace7dd4cda81e8174a6ef33d55c7920cd11cec',33,'2026-09-22 17:40:54.236','2026-08-23 17:40:57.978','2026-08-23 17:40:54.236'),('5badd95254a9ae33fa62f37413a1c0ace50f3e4335796e5484953516c79d7fbe',53,'2026-09-22 18:26:50.003','2026-08-23 18:26:52.681','2026-08-23 18:26:50.003'),('5c26dfe685dd484024aa32cbc6b7ebcbcd4838a3370f221e6d146e00108fae2d',54,'2026-09-22 18:29:29.843','2026-08-23 18:29:30.321','2026-08-23 18:29:29.843'),('63d26bf3e37d2ba45a28f0ce78cb855b63439d78d3185bae8214a04b6cf8e9ac',1,'2026-09-22 14:15:40.405','2026-08-23 14:15:40.477','2026-08-23 14:15:40.405'),('6c86f29c7b592257bea845064e1b7dd518a31a5815976a59b0d07a3a42a82b5a',37,'2026-09-22 17:43:47.365','2026-08-23 17:43:48.606','2026-08-23 17:43:47.365'),('6cae8a71d3af6f0d4cbcc9d5aeb814a0d905876ea2e96cfc34ce4b61f52df1ab',1,'2026-09-22 13:53:11.577','2026-08-23 13:53:11.619','2026-08-23 13:53:11.577'),('6d995a7928ce4ae302b387865b0f8b77ca3fa57e4455b6d0cb54931bf7cfea9e',17,'2026-09-22 15:55:41.444','2026-08-23 15:55:49.335','2026-08-23 15:55:41.444'),('779f8055fc5f1f272e08d68f9ea0d7aaa2f59944b32a74902738b25f917f78ee',36,'2026-09-22 17:43:47.245','2026-08-23 17:43:57.619','2026-08-23 17:43:47.245'),('7d15e1bcb5cbe57bf72851bee341397f48401a0bf53f38fa8d5d6fd70b1e06fd',21,'2026-09-22 15:56:34.848','2026-08-23 15:56:42.759','2026-08-23 15:56:34.848'),('815416b158f445565c4649401df2ee5b537aa9609d4f81e51f1c81375430854a',18,'2026-09-22 15:55:41.543','2026-08-23 15:55:49.380','2026-08-23 15:55:41.543'),('81dfdf255c757a99fb6b8dfcf7878b66b85e53177c257cadf7de783796b44348',1,'2026-09-22 13:51:50.085','2026-08-23 13:51:50.229','2026-08-23 13:51:50.085'),('835f57f23b4c06e5ed0a9cc70c2ced1aa95db38adf701d759c97d256c09fb5e4',35,'2026-09-22 17:41:41.147','2026-08-23 17:41:41.792','2026-08-23 17:41:41.147'),('87c926986c9df6d5bcdec5e16c48e397febbb6a4371aa2feb71f95fad8f74971',1,'2026-09-22 14:07:40.082','2026-08-23 14:07:40.159','2026-08-23 14:07:40.082'),('892b3791d39eca4e7a5f903b3389fd5a659b7c8c76f35000b0abebcf38b3177d',4,'2026-09-22 15:22:54.439','2026-08-23 15:22:59.560','2026-08-23 15:22:54.439'),('8ae5911ba1b57be587cd2c74c6cd3a2dbc38074f530889e2b279dd9a86198c71',29,'2026-09-22 15:57:35.418','2026-08-23 15:57:42.392','2026-08-23 15:57:35.418'),('91f25df69477f15e3fed9177b066a5771824dc514c2d5e0cbd778d30eea4f888',45,'2026-09-22 17:45:57.412','2026-08-23 17:46:04.377','2026-08-23 17:45:57.412'),('922555eb7a9bb4efd4358ee6fcd0d1f651eb5a0bc249db48963b8aa9d25de0a5',10,'2026-09-22 15:23:39.009','2026-08-23 15:23:44.530','2026-08-23 15:23:39.009'),('940a43ce6e6b60a65f072515ff8f3832804a1a93b5494e3e1b157ae39187efc5',32,'2026-09-22 17:40:54.021','2026-08-23 17:41:13.523','2026-08-23 17:40:54.021'),('963be6af68d7d6bd2617d948185872169659eadb321ed53b183dc506dca999e6',2,'2026-09-22 14:25:20.256','2026-08-23 14:25:20.356','2026-08-23 14:25:20.256'),('996d9769a6afc682b31a81b96e4681f65850b7abfab0e08cd7ffa34a891393f2',1,'2026-09-22 13:52:00.736','2026-08-23 13:52:00.925','2026-08-23 13:52:00.736'),('a0f52f070b289beb759ca5e8bf76ba23e35ccc9af83c8bf34b425ac336992e28',49,'2026-09-22 17:56:19.406','2026-08-23 17:56:21.088','2026-08-23 17:56:19.406'),('a4cc77faa1b08d787ea8e02fee4b9f884165d5edde016e164811a116f17a4a29',55,'2026-09-22 18:29:55.246','2026-08-23 18:29:57.250','2026-08-23 18:29:55.246'),('ad5821180b54c7e93186076e376a7a2c0242c9cbe6e4151c589e9e6549cb6ff9',46,'2026-09-22 17:45:57.515','2026-08-23 17:46:04.444','2026-08-23 17:45:57.515'),('af82d83fdf02a949c54a37839617b0cee37c5b45244c0da815569fb60f6b2d8c',1,'2026-09-22 14:06:02.075','2026-08-23 14:06:02.253','2026-08-23 14:06:02.075'),('afb94b5a478b37958075c7976bf2efd1b8b158043c3ccd61d8f3cedb6a455a71',1,'2026-09-22 14:14:42.184','2026-08-23 14:14:42.387','2026-08-23 14:14:42.184'),('b2b41dee4d6b0f7e6047a2ce25fb172c7c0facdfc6079edcf5fee4c82a73d435',1,'2026-09-22 13:51:41.604','2026-08-23 13:51:41.764','2026-08-23 13:51:41.604'),('b85892353e1f6dc6b812d6cf71ac2f9f885aa570c7a4d12361821f3b1609a16e',1,'2026-09-22 13:53:23.805','2026-08-23 13:53:23.833','2026-08-23 13:53:23.805'),('b91ee736f34bf1c2c9278ad32fb32ff10ef9a94d711be00932e151dc7a464444',56,'2026-09-22 18:32:51.506','2026-08-23 18:32:57.314','2026-08-23 18:32:51.506'),('be957e6596b39733eaced350e5d9676647a5a581af603a7443231b167f867cfa',58,'2026-09-22 18:35:26.543','2026-08-23 18:49:49.898','2026-08-23 18:35:26.543'),('bee3ba40061796d11e25844396d4a2790b5adb1c3cb52641de0ca131fc203cc2',16,'2026-09-22 15:55:41.332','2026-08-23 15:55:49.622','2026-08-23 15:55:41.332'),('c0878a90e17968e375c46b4183157dfd9c28f5799ce178cb612f9ba342ae05bf',50,'2026-09-22 17:56:43.411','2026-08-23 17:56:48.964','2026-08-23 17:56:43.411'),('c6add797350b06e4b983ee4060ecdc7453e10ead1cec46e58d9f9cc103f8ba99',40,'2026-09-22 17:45:23.494','2026-08-23 17:45:34.391','2026-08-23 17:45:23.494'),('d137b9468c8e2ea95da7aee8f16e5223db0d90a3a4d29c3a81cb3ce0f2e1faa2',3,'2026-09-22 14:25:27.940','2026-08-23 14:25:28.040','2026-08-23 14:25:27.940'),('dd2b05775b459c756b94e0e7404a51b506f51374697d5b640a669508336eb79c',25,'2026-09-22 15:57:05.491','2026-08-23 15:57:14.049','2026-08-23 15:57:05.491'),('e3b8154ffb95a8b02ff95ecfd40dfc0fde6b33c15e01b7bf4bb4034a21c3b06c',57,'2026-09-22 18:32:51.650','2026-08-23 18:32:52.398','2026-08-23 18:32:51.650'),('ec29e1d201254e003ecd3951fca3388b74a76515470371687876cc8be470f272',14,'2026-09-22 15:24:18.971','2026-08-23 15:24:23.708','2026-08-23 15:24:18.971'),('fadbe87ec3b826360e15ae8f586aadcf7821beb82ba7afa70e4cc6133d70b245',5,'2026-09-22 15:22:54.547','2026-08-23 15:22:54.547','2026-08-23 15:22:54.547'),('fba975915b2cbd0bfc83be21f8fb90409eb535f46cd653d06995c741a685b015',12,'2026-09-22 15:24:18.796','2026-08-23 15:24:26.158','2026-08-23 15:24:18.796'),('fdce7cb46e6c5259fa2d4b177b6b381c17cbddc6d64fb9c7d4bae2223b8b4c16',41,'2026-09-22 17:45:23.566','2026-08-23 17:45:31.942','2026-08-23 17:45:23.566');
/*!40000 ALTER TABLE `user_sessions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_settings`
--

DROP TABLE IF EXISTS `user_settings`;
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

--
-- Dumping data for table `user_settings`
--

LOCK TABLES `user_settings` WRITE;
/*!40000 ALTER TABLE `user_settings` DISABLE KEYS */;
INSERT INTO `user_settings` VALUES (1,'dark',0,0,1,1,1),(2,'dark',0,0,1,1,1),(3,'dark',0,0,1,1,1),(4,'dark',0,0,1,1,1),(5,'dark',0,0,1,1,1),(6,'dark',0,0,1,1,1),(8,'dark',0,0,1,1,1),(9,'dark',0,0,1,1,1),(10,'dark',0,0,1,1,1),(12,'dark',0,0,1,1,1),(13,'dark',0,0,1,1,1),(14,'dark',0,0,1,1,1),(16,'dark',0,0,1,1,1),(17,'dark',0,0,1,1,1),(18,'dark',0,0,1,1,1),(20,'dark',0,0,1,1,1),(21,'dark',0,0,1,1,1),(22,'dark',0,0,1,1,1),(24,'dark',0,0,1,1,1),(25,'dark',0,0,1,1,1),(26,'dark',0,0,1,1,1),(28,'dark',0,0,1,1,1),(29,'dark',0,0,1,1,1),(30,'dark',0,0,1,1,1),(32,'dark',0,0,1,1,1),(33,'dark',0,0,1,1,1),(34,'dark',0,0,1,1,1),(35,'dark',0,0,1,1,1),(36,'dark',0,0,1,1,1),(37,'dark',0,0,1,1,1),(38,'dark',0,0,1,1,1),(39,'dark',0,0,1,1,1),(40,'dark',0,0,1,1,1),(41,'dark',0,0,1,1,1),(42,'dark',0,0,1,1,1),(44,'dark',0,0,1,1,1),(45,'dark',0,0,1,1,1),(46,'dark',0,0,1,1,1),(48,'dark',0,0,1,1,1),(49,'dark',0,0,1,1,1),(50,'dark',0,0,1,1,1),(51,'dark',0,0,1,1,1),(52,'dark',0,0,1,1,1),(53,'dark',0,0,1,1,1),(54,'dark',0,0,1,1,1),(55,'dark',0,0,1,1,1),(56,'dark',0,0,1,1,1),(57,'dark',0,0,1,1,1),(58,'dark',0,0,1,1,1),(59,'dark',0,0,1,1,1);
/*!40000 ALTER TABLE `user_settings` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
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
) ENGINE=InnoDB AUTO_INCREMENT=60 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,'local@takeclipps.test',NULL,'Creator Mode',NULL,'en','Asia/Dhaka',NULL,'2026-08-23 18:55:19.944','2026-08-23 18:55:19.944',NULL),(2,'qa.phase1.1787495119@takeclipps.local','$2y$10$3BWESW6U5JEinvvcamh0AuRJYB7HAwGLcLu2RMIQaqdTNrGQZ9l6m','QA Account',NULL,'en','UTC',NULL,'2026-08-23 14:25:20.227','2026-08-23 14:25:20.227',NULL),(3,'qa.authz.1787495127635@takeclipps.local','$2y$10$ofvAoaT3RY5W4JK5mlJM2uuL4IzaJVww0QCRCNW42QimpVPKbEduC','Authz QA',NULL,'en','UTC',NULL,'2026-08-23 14:25:27.923','2026-08-23 14:25:27.923',NULL),(4,'qa-owner-1787498573799@takeclipps.test','$2y$10$SiJOnhoskyzxUg2sAFjXpuUlLCAwfw3Obmg9bnM6juOJv6saf0v9i','QA owner 1787498573799',NULL,'en','UTC',NULL,'2026-08-23 15:22:54.424','2026-08-23 15:22:54.424',NULL),(5,'qa-reviewer-1787498573799@takeclipps.test','$2y$10$BlHH0/H2i7BKBB/GpNZ5Duy0T2AiTxsXyBl80nyqka9.iwyJmYPiC','QA reviewer 1787498573799',NULL,'en','UTC',NULL,'2026-08-23 15:22:54.540','2026-08-23 15:22:54.540',NULL),(6,'qa-outsider-1787498573799@takeclipps.test','$2y$10$k2Jqp0G28mFPUtRjgxpnvOu8bpkEofHbZxrjgUlN1qjPJ6nnpmytK','QA outsider 1787498573799',NULL,'en','UTC',NULL,'2026-08-23 15:22:54.623','2026-08-23 15:22:54.623',NULL),(8,'qa-owner-1787498618234@takeclipps.test','$2y$10$KjtfvNqng4IBLZRUoZ60MOxKrDVQtl0Y9JW1/j602vJ4i/lDQn9KK','QA owner 1787498618234',NULL,'en','UTC',NULL,'2026-08-23 15:23:38.827','2026-08-23 15:23:38.827',NULL),(9,'qa-reviewer-1787498618234@takeclipps.test','$2y$10$ugVpCY8fjXUmt6TemvtjtuLRsJymy9EAKwRLuVYo6RyFBzdKoO5Qi','QA reviewer 1787498618234',NULL,'en','UTC',NULL,'2026-08-23 15:23:38.934','2026-08-23 15:23:38.934',NULL),(10,'qa-outsider-1787498618234@takeclipps.test','$2y$10$0WdvzSP1szL7aobeKb0vQemoQbsYSSvESIfdWLOKyt2S5bPdSdGK.','QA outsider 1787498618234',NULL,'en','UTC',NULL,'2026-08-23 15:23:39.005','2026-08-23 15:23:39.005',NULL),(12,'qa-owner-1787498658266@takeclipps.test','$2y$10$TXYSMzrEadjDV4QmEBgB8OH6yerF5HCBZkU5.Huf65Bf20SLDfPzu','QA owner 1787498658266',NULL,'en','UTC',NULL,'2026-08-23 15:24:18.783','2026-08-23 15:24:18.783',NULL),(13,'qa-reviewer-1787498658266@takeclipps.test','$2y$10$Dl4BqY1tghrY6H4ZnWMO6uDTbtEUr22GBDLrPJOJcW0qnPN3k558i','QA reviewer 1787498658266',NULL,'en','UTC',NULL,'2026-08-23 15:24:18.884','2026-08-23 15:24:18.884',NULL),(14,'qa-outsider-1787498658266@takeclipps.test','$2y$10$oXfQiOgqXrq5x2Oq.SDS7.QmcxK5i0MS4YW/zwHM5SH7OSZzrdV/O','QA outsider 1787498658266',NULL,'en','UTC',NULL,'2026-08-23 15:24:18.956','2026-08-23 15:24:18.956',NULL),(16,'qa-owner-1787500540698@takeclipps.test','$2y$10$.H1E7pUUr9P/wlKY8Wbdn.cOT/SIjjjOGGcr5BdOu9Ia5ZjAyWUi2','QA owner 1787500540698',NULL,'en','UTC',NULL,'2026-08-23 15:55:41.317','2026-08-23 15:55:41.317',NULL),(17,'qa-reviewer-1787500540698@takeclipps.test','$2y$10$Yk9wbh.UNMYDzsKdwAyuSe69LI4p4GkzvLQSm1ysnQ8FLGzEKuymq','QA reviewer 1787500540698',NULL,'en','UTC',NULL,'2026-08-23 15:55:41.439','2026-08-23 15:55:41.439',NULL),(18,'qa-outsider-1787500540698@takeclipps.test','$2y$10$736.H2J9tUWc8rgAWPcq2enSVMF54F2t4VuSNTISaXv6lqT7iY8Gy','QA outsider 1787500540698',NULL,'en','UTC',NULL,'2026-08-23 15:55:41.532','2026-08-23 15:55:41.532',NULL),(20,'qa-owner-1787500594211@takeclipps.test','$2y$10$vhCzPcNXFlMHpSyHXHuBY.Jf1HjtFKEZVUCyKRDltwxFYJaz3s96e','QA owner 1787500594211',NULL,'en','UTC',NULL,'2026-08-23 15:56:34.731','2026-08-23 15:56:34.731',NULL),(21,'qa-reviewer-1787500594211@takeclipps.test','$2y$10$WbK67266MmGSP.FRJFlfTOezb677rCtW3/zXFAOCPV0lJle1tgu4O','QA reviewer 1787500594211',NULL,'en','UTC',NULL,'2026-08-23 15:56:34.832','2026-08-23 15:56:34.832',NULL),(22,'qa-outsider-1787500594211@takeclipps.test','$2y$10$0AATbu3fHLVcaP4dKDSwCO23TcoVCQIqu5EZBPtL5Qjw5mNPNzbS6','QA outsider 1787500594211',NULL,'en','UTC',NULL,'2026-08-23 15:56:34.932','2026-08-23 15:56:34.932',NULL),(24,'qa-owner-1787500624820@takeclipps.test','$2y$10$Sm5ktYpg541WgJ1mFYr9D.Bplb0dbVrpPxb1/tSf6zXJgxrXsfiHi','QA owner 1787500624820',NULL,'en','UTC',NULL,'2026-08-23 15:57:05.369','2026-08-23 15:57:05.369',NULL),(25,'qa-reviewer-1787500624820@takeclipps.test','$2y$10$Zsy3zH8NWmR0dzcOnuzRgOAN4bECsc7j8Yo.KzhVBEpVl6vkTEDzW','QA reviewer 1787500624820',NULL,'en','UTC',NULL,'2026-08-23 15:57:05.487','2026-08-23 15:57:05.487',NULL),(26,'qa-outsider-1787500624820@takeclipps.test','$2y$10$4cwZAKSCe8O/FzwATAMd9.FMBhiCycw2FupBtYXjNuuxu.qG1SSEi','QA outsider 1787500624820',NULL,'en','UTC',NULL,'2026-08-23 15:57:05.572','2026-08-23 15:57:05.572',NULL),(28,'qa-owner-1787500654808@takeclipps.test','$2y$10$it5Hac5wHpx58jvio8S.xOI7BUr7A5.c1lCNEsI91LS1hx496bOKS','QA owner 1787500654808',NULL,'en','UTC',NULL,'2026-08-23 15:57:35.324','2026-08-23 15:57:35.324',NULL),(29,'qa-reviewer-1787500654808@takeclipps.test','$2y$10$td1eY3nyC5zn3yNmQPasAOC4HsaPSEAE3QBeVngDHjpxFp4xFTRfi','QA reviewer 1787500654808',NULL,'en','UTC',NULL,'2026-08-23 15:57:35.414','2026-08-23 15:57:35.414',NULL),(30,'qa-outsider-1787500654808@takeclipps.test','$2y$10$bQ/M1mkgKbQOEcmLXWd1O.zEyllhKmahOJ8V9LWGSneRwqV8Ke8eC','QA outsider 1787500654808',NULL,'en','UTC',NULL,'2026-08-23 15:57:35.495','2026-08-23 15:57:35.495',NULL),(32,'slice-owner-1787506853385@takeclipps.test','$2y$10$yGJ4rVXgwwuE1wuNPT/IzOQ1hGYWP3uxwoPxuWfgHqiB7NwsqmVGS','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 17:40:53.977','2026-08-23 17:40:53.977',NULL),(33,'slice-outsider-1787506853385@takeclipps.test','$2y$10$mTJErN9pTWQBTb/WtDC2POm9VeYCcBggY/dgVf9rJYFVCYGgGDUoe','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 17:40:54.228','2026-08-23 17:40:54.228',NULL),(34,'slice-owner-1787506900758@takeclipps.test','$2y$10$CFqDCk5TfatcySoU/Yvf6ePvy3Uwhtg0/.UdCcStDB6h.9ckQmeOG','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 17:41:41.016','2026-08-23 17:41:41.016',NULL),(35,'slice-outsider-1787506900758@takeclipps.test','$2y$10$3zLNbwkzK2nCdpbs8uKMqeBedSMsGE7Mg36GIZh1ebdnwdR8rHSi6','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 17:41:41.128','2026-08-23 17:41:41.128',NULL),(36,'slice-owner-1787507027011@takeclipps.test','$2y$10$ZSFvE6mSWBdwJ3FeZuRnTebobfYG4ee9trD70YFyofhG/YlIvuwM2','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 17:43:47.238','2026-08-23 17:43:47.238',NULL),(37,'slice-outsider-1787507027011@takeclipps.test','$2y$10$CBbGSTdOdQQLP50DpnFYN.VECkiyafBqq4T5I8bUmkvAKfe9lJAAS','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 17:43:47.362','2026-08-23 17:43:47.362',NULL),(38,'slice-owner-1787507060319@takeclipps.test','$2y$10$Zl0V7I2wBnlaD7WUORQnSe2PFhmKVjgi3dN5zZXpk9JBuCgWx4IkC','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 17:44:20.566','2026-08-23 17:44:20.566',NULL),(39,'slice-outsider-1787507060319@takeclipps.test','$2y$10$fGw5PdJBh5O0Be5RGGyWj.G.NjY5SZp6GBtHkk37V/9GP9hpp/iBm','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 17:44:20.676','2026-08-23 17:44:20.676',NULL),(40,'qa-owner-1787507123115@takeclipps.test','$2y$10$Yt5NwTy0qLtG6KvSaMHjWu1ZB/BO8UkwB0ll4YjTylqfVqNseaZM.','QA owner 1787507123115',NULL,'en','UTC',NULL,'2026-08-23 17:45:23.482','2026-08-23 17:45:23.482',NULL),(41,'qa-reviewer-1787507123115@takeclipps.test','$2y$10$Lf.OxqhWJfXsxDv/tMoj5.qcbTcrD87ojqt7cFTlCKzWg8k690Oha','QA reviewer 1787507123115',NULL,'en','UTC',NULL,'2026-08-23 17:45:23.563','2026-08-23 17:45:23.563',NULL),(42,'qa-outsider-1787507123115@takeclipps.test','$2y$10$ooUY2SM86/IJ9vhnUEhGHOxTWiqYE/3yShXdqkx8v9hlTl8ktndW6','QA outsider 1787507123115',NULL,'en','UTC',NULL,'2026-08-23 17:45:23.660','2026-08-23 17:45:23.660',NULL),(44,'qa-owner-1787507156971@takeclipps.test','$2y$10$rqm0vuPlFKwLEGb7yZC7.eHfDgmK93vuJhWmB77zHdVi5rthFxofa','QA owner 1787507156971',NULL,'en','UTC',NULL,'2026-08-23 17:45:57.318','2026-08-23 17:45:57.318',NULL),(45,'qa-reviewer-1787507156971@takeclipps.test','$2y$10$lPEF200dM9SsfhJrUmzv3O/Qf6eUiBUikLDPIpuNIWqtPV3pk.pYq','QA reviewer 1787507156971',NULL,'en','UTC',NULL,'2026-08-23 17:45:57.407','2026-08-23 17:45:57.407',NULL),(46,'qa-outsider-1787507156971@takeclipps.test','$2y$10$1ocmqahxGJMPRC3d9t6ZKeDJSivE5b7IBf479pulWLaELpVvB9fEa','QA outsider 1787507156971',NULL,'en','UTC',NULL,'2026-08-23 17:45:57.507','2026-08-23 17:45:57.507',NULL),(48,'slice-owner-1787507778776@takeclipps.test','$2y$10$ImAUecDDnx0ugmuDBdNdC.lnRRFVPK5ZUzgjtQQ/F/VO1GP3laWtu','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 17:56:19.211','2026-08-23 17:56:19.211',NULL),(49,'slice-outsider-1787507778776@takeclipps.test','$2y$10$Zbs8F0sfqkitbKe1hgDNa.saPQ6GgtVo/4tEgt3Z9ZpEP8upk7uuu','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 17:56:19.402','2026-08-23 17:56:19.402',NULL),(50,'slice-owner-1787507803168@takeclipps.test','$2y$10$Dfgj1QTBJLfOPJiEKPK5q.E5ffu6lxwhjNUEgosbJVnbcKD7r/4zi','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 17:56:43.404','2026-08-23 17:56:43.404',NULL),(51,'slice-outsider-1787507803168@takeclipps.test','$2y$10$BpPlmLTKRtsI/LcCoij02uL8vpn5EDrH2//kuVpz1DaFVCi1/0COC','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 17:56:43.572','2026-08-23 17:56:43.572',NULL),(52,'project-owner-1787509609403@takeclipps.test','$2y$10$78MsyunI3OEA/nEkgUXBjOAncqIZs8GIMVi.rvRiarwj1eHh7cZbK','Project owner',NULL,'en','UTC',NULL,'2026-08-23 18:26:49.798','2026-08-23 18:26:49.798',NULL),(53,'project-outsider-1787509609403@takeclipps.test','$2y$10$oerHw3o2ZzXqudb5QB.4buCzIhrgapBhFWLZoCthBIjFCEkLU2u4e','Project outsider',NULL,'en','UTC',NULL,'2026-08-23 18:26:49.985','2026-08-23 18:26:49.985',NULL),(54,'concurrency-1787509769591@takeclipps.test','$2y$10$1s/b5tC//e.ud.Wh5bX3gOy2H.cGErRTDv/lfkbedSqN6GMAwRKXi','Concurrency QA',NULL,'en','UTC',NULL,'2026-08-23 18:29:29.828','2026-08-23 18:29:29.828',NULL),(55,'concurrency-1787509795006@takeclipps.test','$2y$10$LONNCX1n/j5chEXfw9lHW.hv7D0AK1ZjkIuFyaHlWvWaTlIYJgNMy','Concurrency QA',NULL,'en','UTC',NULL,'2026-08-23 18:29:55.239','2026-08-23 18:29:55.239',NULL),(56,'slice-owner-1787509971102@takeclipps.test','$2y$10$EUai5hQnHTTSZj9Iy7k0leDjIgSiou97Wx1viF7U5Uhg028pUFER.','Slice owner',NULL,'en','UTC',NULL,'2026-08-23 18:32:51.499','2026-08-23 18:32:51.499',NULL),(57,'slice-outsider-1787509971102@takeclipps.test','$2y$10$/WP9qMLVZt34mVPKDa1WKuDfSgylPn6WQ9K1CGPb6MGyo3AN4hcEm','Slice outsider',NULL,'en','UTC',NULL,'2026-08-23 18:32:51.646','2026-08-23 18:32:51.646',NULL),(58,'project-owner-1787509982494@takeclipps.test','$2y$10$WQLfvMxhJ7m.PnP5x2fRquXcYY2C4P130ScsPsTDRHj91Z9xD51/.','Project owner',NULL,'en','UTC',NULL,'2026-08-23 18:33:02.714','2026-08-24 00:35:12.688',NULL),(59,'project-outsider-1787509982494@takeclipps.test','$2y$10$5ePHolas2hFWFgv6Mq3QMuLG26jH.ngx1CFvzY3HYwj9Vj/maxPye','Project outsider',NULL,'en','UTC',NULL,'2026-08-23 18:33:02.864','2026-08-23 18:33:02.864',NULL);
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `workspace_members`
--

DROP TABLE IF EXISTS `workspace_members`;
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

--
-- Dumping data for table `workspace_members`
--

LOCK TABLES `workspace_members` WRITE;
/*!40000 ALTER TABLE `workspace_members` DISABLE KEYS */;
INSERT INTO `workspace_members` VALUES (1,1,1,'2026-08-23 18:55:19.955'),(2,2,1,'2026-08-23 14:25:20.250'),(3,3,1,'2026-08-23 14:25:27.935'),(4,4,1,'2026-08-23 15:22:54.434'),(4,5,4,'2026-08-23 21:22:55.195'),(5,5,1,'2026-08-23 15:22:54.546'),(6,6,1,'2026-08-23 15:22:54.625'),(7,8,1,'2026-08-23 15:23:38.844'),(7,9,4,'2026-08-23 21:23:39.502'),(8,9,1,'2026-08-23 15:23:38.936'),(9,10,1,'2026-08-23 15:23:39.006'),(10,12,1,'2026-08-23 15:24:18.790'),(10,13,4,'2026-08-23 21:24:19.533'),(11,13,1,'2026-08-23 15:24:18.886'),(12,14,1,'2026-08-23 15:24:18.958'),(13,16,1,'2026-08-23 15:55:41.327'),(13,17,4,'2026-08-23 21:55:42.104'),(14,17,1,'2026-08-23 15:55:41.442'),(15,18,1,'2026-08-23 15:55:41.541'),(16,20,1,'2026-08-23 15:56:34.739'),(16,21,4,'2026-08-23 21:56:35.517'),(17,21,1,'2026-08-23 15:56:34.844'),(18,22,1,'2026-08-23 15:56:34.942'),(19,24,1,'2026-08-23 15:57:05.376'),(19,25,4,'2026-08-23 21:57:06.119'),(20,25,1,'2026-08-23 15:57:05.488'),(21,26,1,'2026-08-23 15:57:05.574'),(22,28,1,'2026-08-23 15:57:35.327'),(22,29,4,'2026-08-23 21:57:36.012'),(23,29,1,'2026-08-23 15:57:35.416'),(24,30,1,'2026-08-23 15:57:35.497'),(25,32,1,'2026-08-23 17:40:54.007'),(26,33,1,'2026-08-23 17:40:54.232'),(27,34,1,'2026-08-23 17:41:41.020'),(28,35,1,'2026-08-23 17:41:41.144'),(29,36,1,'2026-08-23 17:43:47.243'),(30,37,1,'2026-08-23 17:43:47.364'),(31,38,1,'2026-08-23 17:44:20.570'),(32,39,1,'2026-08-23 17:44:20.677'),(33,40,1,'2026-08-23 17:45:23.493'),(33,41,4,'2026-08-23 23:45:24.222'),(34,41,1,'2026-08-23 17:45:23.565'),(35,42,1,'2026-08-23 17:45:23.661'),(36,44,1,'2026-08-23 17:45:57.321'),(36,45,4,'2026-08-23 23:45:58.034'),(37,45,1,'2026-08-23 17:45:57.409'),(38,46,1,'2026-08-23 17:45:57.512'),(39,48,1,'2026-08-23 17:56:19.238'),(40,49,1,'2026-08-23 17:56:19.405'),(41,50,1,'2026-08-23 17:56:43.408'),(42,51,1,'2026-08-23 17:56:43.574'),(43,52,1,'2026-08-23 18:26:49.808'),(44,53,1,'2026-08-23 18:26:50.001'),(45,54,1,'2026-08-23 18:29:29.838'),(46,55,1,'2026-08-23 18:29:55.244'),(47,56,1,'2026-08-23 18:32:51.503'),(48,57,1,'2026-08-23 18:32:51.649'),(49,58,1,'2026-08-23 18:33:02.720'),(50,59,1,'2026-08-23 18:33:02.867');
/*!40000 ALTER TABLE `workspace_members` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `workspaces`
--

DROP TABLE IF EXISTS `workspaces`;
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
) ENGINE=InnoDB AUTO_INCREMENT=51 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `workspaces`
--

LOCK TABLES `workspaces` WRITE;
/*!40000 ALTER TABLE `workspaces` DISABLE KEYS */;
INSERT INTO `workspaces` VALUES (1,'Personal workspace','personal-local',1,'2026-08-23 18:55:19.951'),(2,'QA Account\'s workspace','workspace-2-fda27a',2,'2026-08-23 14:25:20.240'),(3,'Authz QA\'s workspace','workspace-3-877c9e',3,'2026-08-23 14:25:27.932'),(4,'QA owner 1787498573799\'s workspace','workspace-4-c4e03b',4,'2026-08-23 15:22:54.429'),(5,'QA reviewer 1787498573799\'s workspace','workspace-5-a52754',5,'2026-08-23 15:22:54.544'),(6,'QA outsider 1787498573799\'s workspace','workspace-6-82a275',6,'2026-08-23 15:22:54.625'),(7,'QA owner 1787498618234\'s workspace','workspace-8-2f19a5',8,'2026-08-23 15:23:38.831'),(8,'QA reviewer 1787498618234\'s workspace','workspace-9-afb2f5',9,'2026-08-23 15:23:38.935'),(9,'QA outsider 1787498618234\'s workspace','workspace-10-a5ee11',10,'2026-08-23 15:23:39.006'),(10,'QA owner 1787498658266\'s workspace','workspace-12-16ccef',12,'2026-08-23 15:24:18.786'),(11,'QA reviewer 1787498658266\'s workspace','workspace-13-04c284',13,'2026-08-23 15:24:18.885'),(12,'QA outsider 1787498658266\'s workspace','workspace-14-281881',14,'2026-08-23 15:24:18.958'),(13,'QA owner 1787500540698\'s workspace','workspace-16-00484f',16,'2026-08-23 15:55:41.322'),(14,'QA reviewer 1787500540698\'s workspace','workspace-17-a26800',17,'2026-08-23 15:55:41.441'),(15,'QA outsider 1787500540698\'s workspace','workspace-18-06c55b',18,'2026-08-23 15:55:41.537'),(16,'QA owner 1787500594211\'s workspace','workspace-20-653628',20,'2026-08-23 15:56:34.736'),(17,'QA reviewer 1787500594211\'s workspace','workspace-21-02a10d',21,'2026-08-23 15:56:34.842'),(18,'QA outsider 1787500594211\'s workspace','workspace-22-e52205',22,'2026-08-23 15:56:34.934'),(19,'QA owner 1787500624820\'s workspace','workspace-24-b4610a',24,'2026-08-23 15:57:05.373'),(20,'QA reviewer 1787500624820\'s workspace','workspace-25-7de09d',25,'2026-08-23 15:57:05.488'),(21,'QA outsider 1787500624820\'s workspace','workspace-26-b32f36',26,'2026-08-23 15:57:05.574'),(22,'QA owner 1787500654808\'s workspace','workspace-28-3e10a5',28,'2026-08-23 15:57:35.326'),(23,'QA reviewer 1787500654808\'s workspace','workspace-29-177263',29,'2026-08-23 15:57:35.415'),(24,'QA outsider 1787500654808\'s workspace','workspace-30-f5ac71',30,'2026-08-23 15:57:35.496'),(25,'Slice owner\'s workspace','workspace-32-af9a07',32,'2026-08-23 17:40:53.989'),(26,'Slice outsider\'s workspace','workspace-33-7deb17',33,'2026-08-23 17:40:54.230'),(27,'Slice owner\'s workspace','workspace-34-29bc9b',34,'2026-08-23 17:41:41.019'),(28,'Slice outsider\'s workspace','workspace-35-85cd42',35,'2026-08-23 17:41:41.139'),(29,'Slice owner\'s workspace','workspace-36-244a1e',36,'2026-08-23 17:43:47.241'),(30,'Slice outsider\'s workspace','workspace-37-43c28c',37,'2026-08-23 17:43:47.363'),(31,'Slice owner\'s workspace','workspace-38-3fe16e',38,'2026-08-23 17:44:20.568'),(32,'Slice outsider\'s workspace','workspace-39-f23e28',39,'2026-08-23 17:44:20.677'),(33,'QA owner 1787507123115\'s workspace','workspace-40-cbaaec',40,'2026-08-23 17:45:23.489'),(34,'QA reviewer 1787507123115\'s workspace','workspace-41-651421',41,'2026-08-23 17:45:23.564'),(35,'QA outsider 1787507123115\'s workspace','workspace-42-16252e',42,'2026-08-23 17:45:23.661'),(36,'QA owner 1787507156971\'s workspace','workspace-44-2df456',44,'2026-08-23 17:45:57.319'),(37,'QA reviewer 1787507156971\'s workspace','workspace-45-088998',45,'2026-08-23 17:45:57.408'),(38,'QA outsider 1787507156971\'s workspace','workspace-46-d08859',46,'2026-08-23 17:45:57.509'),(39,'Slice owner\'s workspace','workspace-48-3bdfe2',48,'2026-08-23 17:56:19.233'),(40,'Slice outsider\'s workspace','workspace-49-6a34d7',49,'2026-08-23 17:56:19.404'),(41,'Slice owner\'s workspace','workspace-50-e26743',50,'2026-08-23 17:56:43.406'),(42,'Slice outsider\'s workspace','workspace-51-276f85',51,'2026-08-23 17:56:43.574'),(43,'Project owner\'s workspace','workspace-52-0663aa',52,'2026-08-23 18:26:49.805'),(44,'Project outsider\'s workspace','workspace-53-641e5e',53,'2026-08-23 18:26:49.995'),(45,'Concurrency QA\'s workspace','workspace-54-8429b5',54,'2026-08-23 18:29:29.833'),(46,'Concurrency QA\'s workspace','workspace-55-ebecc7',55,'2026-08-23 18:29:55.242'),(47,'Slice owner\'s workspace','workspace-56-f3d06b',56,'2026-08-23 18:32:51.501'),(48,'Slice outsider\'s workspace','workspace-57-398c91',57,'2026-08-23 18:32:51.648'),(49,'Project owner\'s workspace','workspace-58-d63908',58,'2026-08-23 18:33:02.718'),(50,'Project outsider\'s workspace','workspace-59-90b11c',59,'2026-08-23 18:33:02.866');
/*!40000 ALTER TABLE `workspaces` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping routines for database 'clip_saas'
--
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-08-24  1:03:48
