USE clip_saas;

INSERT INTO roles (role_key, display_name) VALUES
  ('owner','Owner'), ('admin','Administrator'), ('editor','Editor'), ('reviewer','Reviewer'), ('viewer','Viewer');

INSERT INTO project_statuses (status_key, display_name) VALUES
  ('draft','Draft'), ('analyzing','Analyzing'), ('ready','Ready'), ('editing','Editing'), ('rendering','Rendering'), ('complete','Complete'), ('failed','Failed');

INSERT INTO asset_kinds (kind_key, display_name) VALUES
  ('source_video','Source video'), ('music','Music'), ('voiceover','Voice-over'), ('image','Image'), ('logo','Logo'), ('font','Font'), ('render','Render'), ('thumbnail','Thumbnail'), ('caption_file','Caption file'), ('guideline_document','Guideline document');

INSERT INTO asset_roles (role_key, display_name) VALUES
  ('primary_source','Primary source'), ('supporting_source','Supporting source'), ('music_bed','Music bed'), ('b_roll','B-roll'), ('brand','Brand asset'), ('output','Output'), ('guideline_source','Guideline source');

INSERT INTO job_types (type_key, display_name) VALUES
  ('ingest','Ingest media'), ('transcribe','Transcribe'), ('analyze','Analyze'), ('generate','Generate clips'), ('render','Render'), ('publish','Publish'), ('collect_metrics','Collect metrics'), ('guideline_extract','Extract guideline text');

INSERT INTO job_statuses (status_key, display_name, is_terminal) VALUES
  ('queued','Queued',FALSE), ('running','Running',FALSE), ('succeeded','Succeeded',TRUE), ('failed','Failed',TRUE), ('cancelled','Cancelled',TRUE),
  ('needs_review','Needs review',TRUE), ('dead_lettered','Dead lettered',TRUE); 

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

INSERT INTO analysis_types (type_key, display_name) VALUES
  ('transcript','Transcript'), ('shots','Scene and shot detection'), ('audio_events','Audio events'), ('music','Music and beats'), ('niche','Niche classification'), ('narrative','Narrative understanding');

INSERT INTO score_types (score_key, display_name, description) VALUES
  ('hook_strength','Hook strength','Opening curiosity, promise, tension, or proof grounded in source truth.'),
  ('standalone_clarity','Standalone clarity','How well the clip makes sense without the full video.'),
  ('payoff','Payoff','Strength and completeness of the delivered result or insight.'),
  ('retention','Retention potential','Expected ability to hold attention through the clip.'),
  ('visual_dynamics','Visual dynamics','Usable scene, speaker, and motion variety.'),
  ('platform_fit','Platform fit','Fit for target platform, aspect, duration, and audience.'),
  ('truthfulness','Truthfulness','How accurately the hook and edit represent the source.');

INSERT INTO effect_types (effect_key, display_name, effect_scope) VALUES
  ('hard_cut','Hard cut','transition'), ('punch_in','Punch in','video'), ('crossfade','Crossfade','transition'),
  ('flash_accent','Flash accent','overlay'), ('caption_emphasis','Caption emphasis','caption'), ('b_roll_swap','B-roll swap','video'),
  ('music_duck','Music duck','audio'), ('color_grade','Color grade','video'), ('sound_effect','Sound effect','audio');

INSERT INTO feedback_types (type_key, display_name, polarity) VALUES
  ('candidate_selected','Candidate selected','positive'), ('candidate_liked','Candidate liked','positive'),
  ('candidate_disliked','Candidate disliked','negative'), ('candidate_rejected','Candidate rejected','negative'),
  ('boundary_changed','Clip boundary changed','mixed'), ('hook_changed','Hook changed','mixed'),
  ('caption_corrected','Caption corrected','mixed'), ('effect_removed','Effect removed','negative'),
  ('effect_kept','Effect kept','positive'), ('exported','Clip exported','positive');

INSERT INTO preference_types (preference_key, display_name, value_schema) VALUES
  ('clip_duration','Preferred clip duration',JSON_OBJECT('type','range_ms')),
  ('hook_family','Preferred hook reasoning',JSON_OBJECT('type','hook_family_id')),
  ('edit_intensity','Preferred editing intensity',JSON_OBJECT('type','enum','values',JSON_ARRAY('calm','balanced','energetic'))),
  ('caption_style','Preferred caption style',JSON_OBJECT('type','caption_style_id')),
  ('transition_density','Preferred transition density',JSON_OBJECT('type','number')),
  ('beat_sync_strength','Preferred beat sync strength',JSON_OBJECT('type','enum','values',JSON_ARRAY('subtle','balanced','high')));

INSERT INTO niches (parent_niche_id, niche_key, display_name, description) VALUES
  (NULL,'business','Business','Business, entrepreneurship, and commerce.'),
  (NULL,'education','Education','Tutorials, explainers, and skill building.'),
  (NULL,'entertainment','Entertainment','Story, humor, commentary, and culture.'),
  (NULL,'technology','Technology','Software, devices, AI, and technical workflows.'),
  (NULL,'lifestyle','Lifestyle','Health, travel, food, fashion, and daily life.');
