<?php
declare(strict_types=1);

final class EditHistoryConflict extends RuntimeException
{
    public function __construct(public readonly string $errorCode, string $message, public readonly ?int $currentVersionId = null)
    {
        parent::__construct($message);
    }
}

final class EditHistoryService
{
    private const STATE_SCHEMA = 'edit-state.v1';
    private const CONTEXT_SCHEMA = 'context-envelope.v1';
    private const SOURCES = ['manual','chat','regeneration','repair','undo','restore'];
    private const PUBLIC_SOURCE = 'manual';
    private const LOCKS = ['boundaries','captions','hook','music','reframe'];
    private const REF_TYPES = ['processing_job','render_job','render_output','quality_result','compliance_result','repair_attempt'];
    private const STATE_KEYS = [
        'source_start_ms','source_end_ms','hook_text','captions_enabled','caption_style_id',
        'caption_placement','source_text_policy','caption_cues','reframe_mode','music_asset_id',
        'music_mix_percent','speech_ducking_enabled','beat_sync_strength',
    ];

    public static function normalizeSourceKind(string $sourceKind, bool $trustedServerSource): string
    {
        if (!in_array($sourceKind, self::SOURCES, true)) throw new InvalidArgumentException('Unsupported edit source.');
        if (!$trustedServerSource && $sourceKind !== self::PUBLIC_SOURCE) throw new InvalidArgumentException('Untrusted callers can create manual edits only.');
        return $sourceKind;
    }

    public static function normalizeLocks(mixed $locks): array
    {
        if ($locks === null) return [];
        if (!is_array($locks)) throw new InvalidArgumentException('Locks must be an array.');
        $normalized = [];
        foreach ($locks as $lock) {
            $value = trim((string)$lock);
            if (!in_array($value, self::LOCKS, true)) throw new InvalidArgumentException('Unsupported edit lock.');
            $normalized[$value] = true;
        }
        $result = array_keys($normalized);
        sort($result, SORT_STRING);
        return $result;
    }

    public static function normalizeState(array $state, int $sourceDurationMs): array
    {
        $start = filter_var($state['source_start_ms'] ?? $state['start_ms'] ?? null, FILTER_VALIDATE_INT);
        $end = filter_var($state['source_end_ms'] ?? $state['end_ms'] ?? null, FILTER_VALIDATE_INT);
        if ($start === false || $end === false || $start < 0 || $end <= $start || $end > $sourceDurationMs) {
            throw new InvalidArgumentException('Edit boundaries must be inside the selected source video.');
        }
        $hook = trim((string)($state['hook_text'] ?? ''));
        if (mb_strlen($hook) > 500) throw new InvalidArgumentException('Hook text is too long.');
        $placement = (string)($state['caption_placement'] ?? 'auto');
        if (!in_array($placement, ['auto','top','bottom'], true)) throw new InvalidArgumentException('Unsupported caption placement.');
        $sourcePolicy = (string)($state['source_text_policy'] ?? 'auto');
        if (!in_array($sourcePolicy, ['auto','always'], true)) throw new InvalidArgumentException('Unsupported source text policy.');
        $reframe = (string)($state['reframe_mode'] ?? 'auto');
        if (!in_array($reframe, ['speaker','face','object','manual','auto'], true)) throw new InvalidArgumentException('Unsupported reframe mode.');
        $beat = (string)($state['beat_sync_strength'] ?? 'balanced');
        if (!in_array($beat, ['subtle','balanced','high'], true)) throw new InvalidArgumentException('Unsupported beat-sync strength.');
        $style = filter_var($state['caption_style_id'] ?? 1, FILTER_VALIDATE_INT);
        if (!$style || $style < 1) throw new InvalidArgumentException('Invalid caption style.');
        $music = $state['music_asset_id'] ?? null;
        if ($music !== null && $music !== '') {
            $music = filter_var($music, FILTER_VALIDATE_INT);
            if (!$music || $music < 1) throw new InvalidArgumentException('Invalid music asset.');
        } else $music = null;
        $mix = (float)($state['music_mix_percent'] ?? 20.0);
        if (!is_finite($mix) || $mix < 0 || $mix > 100) throw new InvalidArgumentException('Invalid music mix.');
        $cues = $state['caption_cues'] ?? [];
        if (!is_array($cues)) throw new InvalidArgumentException('Caption cues must be an array.');
        $normalizedCues = [];
        $seen = [];
        foreach ($cues as $cue) {
            if (!is_array($cue)) throw new InvalidArgumentException('Invalid caption cue.');
            $sequence = filter_var($cue['sequence_no'] ?? null, FILTER_VALIDATE_INT);
            $cueStart = filter_var($cue['start_ms'] ?? null, FILTER_VALIDATE_INT);
            $cueEnd = filter_var($cue['end_ms'] ?? null, FILTER_VALIDATE_INT);
            $text = trim((string)($cue['text'] ?? $cue['cue_text'] ?? ''));
            if (!$sequence || isset($seen[$sequence]) || $cueStart === false || $cueEnd === false || $cueStart < 0 || $cueEnd <= $cueStart || $cueEnd > ($end - $start) || $text === '' || mb_strlen($text) > 1000) {
                throw new InvalidArgumentException('Invalid caption cue.');
            }
            $seen[$sequence] = true;
            $confidence = $cue['confidence'] ?? null;
            if ($confidence !== null) {
                $confidence = (float)$confidence;
                if (!is_finite($confidence) || $confidence < 0 || $confidence > 1) throw new InvalidArgumentException('Invalid caption confidence.');
            }
            $sourceSegmentId = $cue['source_segment_id'] ?? $cue['source_transcript_segment_id'] ?? null;
            if ($sourceSegmentId !== null) {
                $sourceSegmentId = filter_var($sourceSegmentId, FILTER_VALIDATE_INT);
                if (!$sourceSegmentId) throw new InvalidArgumentException('Invalid transcript segment reference.');
            }
            $normalizedCues[] = [
                'sequence_no' => (int)$sequence,
                'start_ms' => (int)$cueStart,
                'end_ms' => (int)$cueEnd,
                'text' => $text,
                'confidence' => $confidence,
                'source_segment_id' => $sourceSegmentId === null ? null : (int)$sourceSegmentId,
            ];
        }
        usort($normalizedCues, static fn(array $a, array $b): int => $a['sequence_no'] <=> $b['sequence_no']);
        return [
            'schema_version' => self::STATE_SCHEMA,
            'source_start_ms' => (int)$start,
            'source_end_ms' => (int)$end,
            'hook_text' => $hook,
            'captions_enabled' => filter_var($state['captions_enabled'] ?? true, FILTER_VALIDATE_BOOLEAN),
            'caption_style_id' => (int)$style,
            'caption_placement' => $placement,
            'source_text_policy' => $sourcePolicy,
            'caption_cues' => $normalizedCues,
            'reframe_mode' => $reframe,
            'music_asset_id' => $music === null ? null : (int)$music,
            'music_mix_percent' => round($mix, 2),
            'speech_ducking_enabled' => filter_var($state['speech_ducking_enabled'] ?? true, FILTER_VALIDATE_BOOLEAN),
            'beat_sync_strength' => $beat,
        ];
    }

    public static function affectedProperties(array $parent, array $next): array
    {
        $affected = [];
        foreach (self::STATE_KEYS as $key) {
            if (self::canonicalJson($parent[$key] ?? null) !== self::canonicalJson($next[$key] ?? null)) $affected[] = $key;
        }
        sort($affected, SORT_STRING);
        return $affected;
    }

    public static function preservedProperties(array $parent, array $next): array
    {
        $affected = array_flip(self::affectedProperties($parent, $next));
        $preserved = array_values(array_filter(self::STATE_KEYS, static fn(string $key): bool => !isset($affected[$key])));
        sort($preserved, SORT_STRING);
        return $preserved;
    }

    public static function stateChecksum(array $state): string
    {
        return hash('sha256', self::canonicalJson($state));
    }

    public static function saveDraft(PDO $pdo, array $candidate, int $userId, int $expectedParentId, array $state): array
    {
        $edit = self::lockEdit($pdo, $candidate, $userId, false);
        if (!$edit || (int)$edit['current_edit_version_id'] !== $expectedParentId) {
            throw new EditHistoryConflict('stale_edit_version', 'Refresh before saving this draft.', $edit ? (int)$edit['current_edit_version_id'] : null);
        }
        $snapshot = self::normalizeState($state, (int)$candidate['source_duration_ms']);
        $statement = $pdo->prepare(
            "INSERT INTO edit_drafts(edit_id,user_id,base_edit_version_id,draft_schema_version,state_snapshot,revision)
             VALUES(?,?,?,'edit-draft.v1',?,1)
             ON DUPLICATE KEY UPDATE base_edit_version_id=VALUES(base_edit_version_id),state_snapshot=VALUES(state_snapshot),revision=revision+1,updated_at=UTC_TIMESTAMP(3)"
        );
        $statement->execute([(int)$edit['edit_id'],$userId,$expectedParentId,self::json($snapshot)]);
        $query = $pdo->prepare('SELECT edit_draft_id,base_edit_version_id,revision,updated_at FROM edit_drafts WHERE edit_id=? AND user_id=?');
        $query->execute([(int)$edit['edit_id'],$userId]);
        return $query->fetch() ?: [];
    }

    public static function commit(
        PDO $pdo,
        array $candidate,
        int $actorUserId,
        ?int $expectedParentId,
        string $requestId,
        array $state,
        string $sourceKind = 'manual',
        bool $trustedServerSource = false,
        string $requestSource = 'editor:manual',
        string $actionKey = 'commit_edit',
        ?string $instruction = null,
        array $locks = [],
        ?int $restoredFromVersionId = null,
        string $actorType = 'user'
    ): array {
        if (!$pdo->inTransaction()) throw new LogicException('Edit commits require an active transaction.');
        $sourceKind = self::normalizeSourceKind($sourceKind, $trustedServerSource);
        if (!in_array($actorType, ['user','system','request'], true)) throw new InvalidArgumentException('Unsupported edit actor type.');
        if (!preg_match('/^[A-Za-z0-9][A-Za-z0-9._:-]{7,63}$/', $requestId)) throw new InvalidArgumentException('Invalid edit request identity.');
        if (!preg_match('/^[a-z][a-z0-9_.:-]{2,79}$/', $requestSource)) throw new InvalidArgumentException('Invalid request source.');
        if (!preg_match('/^[a-z][a-z0-9_.:-]{2,79}$/', $actionKey)) throw new InvalidArgumentException('Invalid action key.');
        if ($instruction !== null && mb_strlen($instruction) > 2000) throw new InvalidArgumentException('Edit instruction is too long.');
        $locks = self::normalizeLocks($locks);
        $snapshot = self::normalizeState($state, (int)$candidate['source_duration_ms']);
        self::validateMusicAsset($pdo, $candidate, $snapshot['music_asset_id']);

        $edit = self::lockEdit($pdo, $candidate, $actorUserId, true);
        $editId = (int)$edit['edit_id'];
        $replay = $pdo->prepare('SELECT edit_version_id,version_no,parent_edit_version_id,source_kind FROM edit_versions WHERE edit_id=? AND request_id=?');
        $replay->execute([$editId,$requestId]);
        if ($existing = $replay->fetch()) return $existing + ['idempotent_replay' => true,'edit_id' => $editId];

        $currentId = $edit['current_edit_version_id'] === null ? null : (int)$edit['current_edit_version_id'];
        if ($currentId !== $expectedParentId) {
            throw new EditHistoryConflict('stale_edit_version', 'A newer edit version exists. Refresh, merge, or retry.', $currentId);
        }
        $parent = null;
        $versionNo = 1;
        if ($currentId !== null) {
            $parentQuery = $pdo->prepare('SELECT edit_version_id,version_no,state_snapshot FROM edit_versions WHERE edit_version_id=? AND edit_id=?');
            $parentQuery->execute([$currentId,$editId]);
            $parent = $parentQuery->fetch();
            if (!$parent) throw new EditHistoryConflict('stale_edit_version', 'The current edit parent is unavailable.', $currentId);
            $versionNo = (int)$parent['version_no'] + 1;
        }
        if ($restoredFromVersionId !== null) {
            $snapshot = self::cloneVersionState($pdo, $editId, $restoredFromVersionId, $currentId);
        }
        $parentState = $parent ? self::decodeJson((string)$parent['state_snapshot']) : [];
        $affected = $parent ? self::affectedProperties($parentState, $snapshot) : self::STATE_KEYS;
        sort($affected, SORT_STRING);
        $preserved = $parent ? self::preservedProperties($parentState, $snapshot) : [];
        foreach ($locks as $lock) {
            $covered = match ($lock) {
                'boundaries' => ['source_start_ms','source_end_ms'],
                'captions' => ['captions_enabled','caption_style_id','caption_placement','source_text_policy','caption_cues'],
                'hook' => ['hook_text'], 'music' => ['music_asset_id','music_mix_percent','speech_ducking_enabled','beat_sync_strength'],
                'reframe' => ['reframe_mode'], default => [],
            };
            if (array_intersect($covered, $affected)) throw new EditHistoryConflict('lock_conflict', "The {$lock} lock would be changed.", $currentId);
        }

        $context = self::context($candidate, $actorUserId, $requestId);
        $components = ['edit_history' => 'edit-history.v1','state_schema' => self::STATE_SCHEMA,'context_schema' => self::CONTEXT_SCHEMA,'caption_builder' => 'caption-builder.v1','render_plan' => 'render-plan.v1','release_manifest_checksum'=>(string)($candidate['release_manifest_checksum'] ?? 'unavailable')];
        $checksum = hash('sha256', self::canonicalJson(['edit_id'=>$editId,'version_no'=>$versionNo,'parent'=>$currentId,'source'=>$sourceKind,'context'=>$context,'state'=>$snapshot,'locks'=>$locks,'components'=>$components]));
        $insert = $pdo->prepare(
            'INSERT INTO edit_versions(
              edit_id,parent_edit_version_id,restored_from_edit_version_id,version_no,created_by_user_id,actor_type,source_kind,request_source,request_id,action_key,instruction_text,
              context_schema_version,workspace_id,project_id,video_id,clip_candidate_id,guideline_version_id,chat_scope_key,generation_run_id,processing_job_id,release_snapshot_id,project_defaults_revision,policy_version_id,
              state_schema_version,state_snapshot,affected_properties,preserved_properties,locks_snapshot,component_versions,version_checksum,change_summary,duration_ms
             ) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)'
        );
        $insert->execute([
            $editId,$currentId,$restoredFromVersionId,$versionNo,$actorUserId,$actorType,$sourceKind,$requestSource,$requestId,$actionKey,$instruction,
            self::CONTEXT_SCHEMA,$context['workspace_id'],$context['project_id'],$context['video_id'],$context['clip_candidate_id'],$context['guideline_version_id'],$context['chat_scope_key'],$context['generation_run_id'],$context['processing_job_id'],$context['release_snapshot_id'],$context['project_defaults_revision'],$context['policy_version_id'],
            self::STATE_SCHEMA,self::json($snapshot),self::json($affected),self::json($preserved),self::json($locks),self::json($components),$checksum,
            self::summary($sourceKind, $actionKey),$snapshot['source_end_ms']-$snapshot['source_start_ms'],
        ]);
        $versionId = (int)$pdo->lastInsertId();
        self::persistVersionState($pdo, $versionId, $candidate, $snapshot);
        $pdo->prepare('UPDATE edits SET current_edit_version_id=? WHERE edit_id=?')->execute([$versionId,$editId]);
        $pdo->prepare('DELETE FROM edit_drafts WHERE edit_id=? AND user_id=?')->execute([$editId,$actorUserId]);
        return [
            'edit_id'=>$editId,'edit_version_id'=>$versionId,'version_no'=>$versionNo,'parent_edit_version_id'=>$currentId,
            'restored_from_edit_version_id'=>$restoredFromVersionId,'source_kind'=>$sourceKind,'idempotent_replay'=>false,
            'state'=>$snapshot,'context'=>$context,'affected_properties'=>$affected,'preserved_properties'=>$preserved,'locks'=>$locks,'version_checksum'=>$checksum,
        ];
    }

    public static function restore(PDO $pdo, array $candidate, int $actorUserId, int $expectedParentId, int $targetVersionId, string $requestId, bool $undo): array
    {
        $kind = $undo ? 'undo' : 'restore';
        return self::commit($pdo,$candidate,$actorUserId,$expectedParentId,$requestId,[
            'source_start_ms'=>0,'source_end_ms'=>1,
        ],$kind,true,"editor:{$kind}",$kind,$undo ? 'Undo to selected checkpoint' : 'Restore selected checkpoint',[],$targetVersionId,'user');
    }

    public static function history(PDO $pdo, int $editId, int $userId): array
    {
        $auth = $pdo->prepare('SELECT e.current_edit_version_id FROM edits e JOIN projects p ON p.project_id=e.project_id JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE e.edit_id=? AND wm.user_id=?');
        $auth->execute([$editId,$userId]);
        $current = $auth->fetchColumn();
        if ($current === false) return [];
        $query = $pdo->prepare(
            'SELECT ev.edit_version_id,ev.parent_edit_version_id,ev.restored_from_edit_version_id,ev.version_no,ev.created_by_user_id,u.display_name,
                    ev.actor_type,ev.source_kind,ev.request_source,ev.request_id,ev.action_key,ev.instruction_text,ev.workspace_id,ev.project_id,ev.video_id,
                    ev.clip_candidate_id,ev.guideline_version_id,ev.chat_scope_key,ev.generation_run_id,ev.processing_job_id,ev.release_snapshot_id,ev.project_defaults_revision,ev.policy_version_id,
                    ev.affected_properties,ev.preserved_properties,ev.locks_snapshot,ev.component_versions,ev.version_checksum,ev.change_summary,ev.duration_ms,ev.created_at,
                    (SELECT COUNT(*) FROM edit_version_qa_references qr WHERE qr.edit_version_id=ev.edit_version_id) qa_reference_count
             FROM edit_versions ev JOIN users u ON u.user_id=ev.created_by_user_id WHERE ev.edit_id=? ORDER BY ev.version_no DESC'
        );
        $query->execute([$editId]);
        $versions = $query->fetchAll();
        foreach ($versions as &$version) {
            foreach (['affected_properties','preserved_properties','locks_snapshot','component_versions'] as $key) $version[$key] = self::decodeJson((string)$version[$key]);
            $version['is_current'] = (int)$version['edit_version_id'] === (int)$current;
        }
        unset($version);
        return $versions;
    }

    public static function draft(PDO $pdo, int $editId, int $userId): ?array
    {
        $query = $pdo->prepare('SELECT edit_draft_id,base_edit_version_id,draft_schema_version,state_snapshot,revision,created_at,updated_at FROM edit_drafts WHERE edit_id=? AND user_id=?');
        $query->execute([$editId,$userId]);
        $draft = $query->fetch();
        if (!$draft) return null;
        $draft['state_snapshot'] = self::decodeJson((string)$draft['state_snapshot']);
        return $draft;
    }

    public static function addQaReference(PDO $pdo, int $editVersionId, string $type, int $referenceId, ?int $userId = null, array $data = []): void
    {
        if (!in_array($type, self::REF_TYPES, true) || $referenceId < 1) throw new InvalidArgumentException('Invalid QA reference.');
        $pdo->prepare('INSERT IGNORE INTO edit_version_qa_references(edit_version_id,reference_type,reference_id,recorded_by_user_id,reference_data) VALUES(?,?,?,?,?)')
            ->execute([$editVersionId,$type,$referenceId,$userId,$data ? self::json($data) : null]);
    }

    private static function lockEdit(PDO $pdo, array $candidate, int $userId, bool $create): ?array
    {
        $query = $pdo->prepare('SELECT edit_id,current_edit_version_id FROM edits WHERE clip_candidate_id=? AND project_id=? AND video_id=? FOR UPDATE');
        $query->execute([(int)$candidate['clip_candidate_id'],(int)$candidate['project_id'],(int)$candidate['video_id']]);
        $edit = $query->fetch();
        if ($edit || !$create) return $edit ?: null;
        $insert = $pdo->prepare('INSERT INTO edits(project_id,video_id,clip_candidate_id,created_by_user_id,name) VALUES(?,?,?,?,?)');
        $insert->execute([(int)$candidate['project_id'],(int)$candidate['video_id'],(int)$candidate['clip_candidate_id'],$userId,(string)$candidate['title']]);
        return ['edit_id'=>(int)$pdo->lastInsertId(),'current_edit_version_id'=>null];
    }

    private static function context(array $candidate, int $userId, string $requestId): array
    {
        return [
            'schema_version'=>self::CONTEXT_SCHEMA,'request_id'=>$requestId,'user_id'=>$userId,
            'workspace_id'=>(int)$candidate['workspace_id'],'project_id'=>(int)$candidate['project_id'],'video_id'=>(int)$candidate['video_id'],
            'media_asset_id'=>(int)$candidate['source_asset_id'],'clip_candidate_id'=>(int)$candidate['clip_candidate_id'],
            'guideline_version_id'=>self::nullableInt($candidate['guideline_version_id'] ?? null),'chat_scope_key'=>null,
            'generation_run_id'=>self::nullableInt($candidate['generation_run_id'] ?? null),'processing_job_id'=>self::nullableInt($candidate['generation_processing_job_id'] ?? null),'release_snapshot_id'=>self::nullableInt($candidate['release_snapshot_id'] ?? null),
            'project_defaults_revision'=>self::nullableInt($candidate['project_defaults_revision'] ?? null),'policy_version_id'=>self::nullableInt($candidate['policy_version_id'] ?? null),
        ];
    }

    private static function persistVersionState(PDO $pdo, int $versionId, array $candidate, array $state): void
    {
        $pdo->prepare('INSERT INTO edit_segments(edit_version_id,media_asset_id,sequence_no,source_start_ms,source_end_ms,output_start_ms) VALUES(?,?,1,?,?,0)')
            ->execute([$versionId,(int)$candidate['source_asset_id'],$state['source_start_ms'],$state['source_end_ms']]);
        $pdo->prepare("INSERT INTO reframe_tracks(edit_version_id,aspect_ratio,tracking_mode) VALUES(?,'9:16',?)")->execute([$versionId,$state['reframe_mode']]);
        if ($state['captions_enabled'] && $state['caption_cues']) {
            $pdo->prepare("INSERT INTO caption_tracks(edit_version_id,caption_style_id,language_code,name,is_burned_in,placement,source_text_policy) VALUES(?,?,?,'Primary captions',TRUE,?,?)")
                ->execute([$versionId,$state['caption_style_id'],$candidate['language_code'] ?: 'und',$state['caption_placement'],$state['source_text_policy']]);
            $trackId = (int)$pdo->lastInsertId();
            $cueInsert = $pdo->prepare('INSERT INTO caption_cues(caption_track_id,sequence_no,source_transcript_segment_id,start_ms,end_ms,cue_text,confidence) VALUES(?,?,?,?,?,?,?)');
            foreach ($state['caption_cues'] as $cue) $cueInsert->execute([$trackId,$cue['sequence_no'],$cue['source_segment_id'],$cue['start_ms'],$cue['end_ms'],$cue['text'],$cue['confidence']]);
        }
        if ($state['music_asset_id']) {
            $pdo->prepare("INSERT INTO edit_audio_tracks(edit_version_id,media_asset_id,track_role,mix_percent,speech_ducking_enabled) VALUES(?,?,'music',?,?)")
                ->execute([$versionId,$state['music_asset_id'],$state['music_mix_percent'],$state['speech_ducking_enabled']]);
        }
    }

    private static function cloneVersionState(PDO $pdo, int $editId, int $targetVersionId, ?int $currentVersionId): array
    {
        $target = $pdo->prepare('SELECT state_snapshot FROM edit_versions WHERE edit_version_id=? AND edit_id=?');
        $target->execute([$targetVersionId,$editId]);
        $targetState = $target->fetchColumn();
        if ($targetState === false) throw new EditHistoryConflict('restore_target_mismatch', 'The selected checkpoint does not belong to this edit.', $currentVersionId);
        return self::decodeJson((string)$targetState);
    }

    private static function validateMusicAsset(PDO $pdo, array $candidate, ?int $musicAssetId): void
    {
        if ($musicAssetId === null) return;
        $query = $pdo->prepare("SELECT 1 FROM media_assets ma JOIN asset_kinds ak ON ak.asset_kind_id=ma.asset_kind_id WHERE ma.media_asset_id=? AND ma.workspace_id=? AND ma.deleted_at IS NULL AND ak.kind_key='music'");
        $query->execute([$musicAssetId,(int)$candidate['workspace_id']]);
        if (!$query->fetchColumn()) throw new InvalidArgumentException('Music asset is outside this workspace.');
    }

    private static function summary(string $sourceKind, string $actionKey): string
    {
        return ucfirst($sourceKind) . ' edit · ' . str_replace(['_','-'], ' ', $actionKey);
    }

    private static function json(mixed $value): string
    {
        return json_encode($value, JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    }

    private static function decodeJson(string $value): array
    {
        $decoded = json_decode($value, true, 64, JSON_THROW_ON_ERROR);
        if (!is_array($decoded)) throw new RuntimeException('Invalid stored edit state.');
        return $decoded;
    }

    private static function canonicalJson(mixed $value): string
    {
        $normalize = static function (mixed $item) use (&$normalize): mixed {
            if (!is_array($item)) return $item;
            if (!array_is_list($item)) ksort($item, SORT_STRING);
            foreach ($item as $key => $child) $item[$key] = $normalize($child);
            return $item;
        };
        return self::json($normalize($value));
    }

    private static function nullableInt(mixed $value): ?int
    {
        return $value === null || $value === '' ? null : (int)$value;
    }
}
