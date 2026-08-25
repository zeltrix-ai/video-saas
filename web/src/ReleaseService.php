<?php
declare(strict_types=1);

final class ReleaseService
{
    public const MANIFEST_SCHEMA = 'release-manifest.v1';
    public const EVENT_SCHEMA = 'telemetry-event.v1';
    public const REQUIRED_SLOTS = ['model','prompt','schema','policy','guideline','creative_library','renderer','dependency','hardware','dataset'];
    private const MANAGE_ROLES = ['owner','admin'];
    private const SAFE_DIMENSIONS = ['operation','stage','error_code','duration_ms','input_class','job_type','status','attempt_no','component_key','version_label'];
    private const SENSITIVE_DIMENSIONS = ['text','transcript','prompt','prompt_text','instruction','source_path','path','url','sql','command','ffmpeg','email','filename'];

    public static function canManage(string $role): bool
    {
        return in_array($role, self::MANAGE_ROLES, true);
    }

    public static function sanitizeDimensions(array $dimensions): array
    {
        $safe = [];
        foreach ($dimensions as $key => $value) {
            $normalized = strtolower(trim((string)$key));
            if (in_array($normalized, self::SENSITIVE_DIMENSIONS, true) || !in_array($normalized, self::SAFE_DIMENSIONS, true)) {
                throw new DomainException('sensitive_dimension');
            }
            if (!is_scalar($value) && $value !== null) throw new DomainException('sensitive_dimension');
            $safe[$normalized] = is_string($value) ? mb_substr($value, 0, 160) : $value;
        }
        ksort($safe, SORT_STRING);
        return $safe;
    }

    public static function classifyAlert(array $events, array $rule): array
    {
        $total = count($events);
        $failures = 0;
        $inputs = [];
        foreach ($events as $event) {
            if (($event['outcome'] ?? null) === 'failure') {
                $failures++;
                $key = trim((string)($event['input_key'] ?? ''));
                if ($key !== '') $inputs[$key] = true;
            }
        }
        $rate = $total ? $failures / $total : 0.0;
        $triggered = $total >= (int)$rule['minimum_events']
            && count($inputs) >= (int)$rule['minimum_distinct_inputs']
            && $rate >= (float)$rule['failure_rate_threshold'];
        return [
            'classification' => $triggered ? 'systemic' : 'isolated', 'triggered' => $triggered,
            'event_count' => $total, 'failure_count' => $failures, 'distinct_input_count' => count($inputs),
            'failure_rate' => round($rate, 5),
        ];
    }

    public static function retentionExpiry(string $occurredAt, int $days): string
    {
        if ($days < 1 || $days > 365) throw new InvalidArgumentException('Invalid telemetry retention.');
        $time = new DateTimeImmutable($occurredAt, new DateTimeZone('UTC'));
        return $time->modify("+{$days} days")->format('Y-m-d H:i:s.v');
    }

    public static function validateManifest(array $manifest): bool
    {
        if (array_keys($manifest) !== self::REQUIRED_SLOTS) {
            $keys = array_keys($manifest); sort($keys, SORT_STRING);
            $required = self::REQUIRED_SLOTS; sort($required, SORT_STRING);
            if ($keys !== $required) throw new InvalidArgumentException('release_manifest_slots');
        }
        foreach (self::REQUIRED_SLOTS as $slot) {
            $entry = $manifest[$slot] ?? null;
            if (!is_array($entry) || !in_array($entry['availability'] ?? null, ['recorded','unavailable','not_applicable'], true)) throw new InvalidArgumentException('release_manifest_entry');
            if ($entry['availability'] === 'recorded') {
                if (!isset($entry['components']) || !is_array($entry['components']) || !$entry['components']) throw new InvalidArgumentException('release_manifest_component');
                foreach ($entry['components'] as $component) {
                    if (!is_array($component) || trim((string)($component['key'] ?? '')) === '' || trim((string)($component['version'] ?? '')) === '') throw new InvalidArgumentException('release_manifest_component');
                }
            } elseif (trim((string)($entry['reason'] ?? '')) === '') throw new InvalidArgumentException('release_manifest_reason');
        }
        return true;
    }

    public static function authorize(PDO $pdo, int $workspaceId, int $userId, bool $manage = true): string
    {
        $query = $pdo->prepare('SELECT r.role_key FROM workspace_members wm JOIN roles r ON r.role_id=wm.role_id WHERE wm.workspace_id=? AND wm.user_id=?');
        $query->execute([$workspaceId,$userId]);
        $role = $query->fetchColumn();
        if ($role === false || ($manage && !self::canManage((string)$role))) throw new DomainException('forbidden');
        return (string)$role;
    }

    public static function ensureWorkspacePointer(PDO $pdo, int $workspaceId, int $actorUserId): array
    {
        self::authorize($pdo,$workspaceId,$actorUserId,false);
        $query = $pdo->prepare('SELECT wrp.*,rb.version_label,rb.manifest_schema_version,rb.manifest,rb.manifest_checksum,rb.rollback_release_bundle_id FROM workspace_release_pointers wrp JOIN release_bundles rb ON rb.release_bundle_id=wrp.current_release_bundle_id WHERE wrp.workspace_id=?');
        $query->execute([$workspaceId]);
        if ($pointer = $query->fetch()) return self::decodePointer($pointer);

        $manifest = self::repositoryManifest($pdo);
        self::validateManifest($manifest);
        $manifestJson = self::canonicalJson($manifest);
        $checksum = hash('sha256',$manifestJson);
        $label = 'repository-baseline-' . substr($checksum,0,12);
        $existing = $pdo->prepare('SELECT release_bundle_id FROM release_bundles WHERE workspace_id=? AND version_label=?');
        $existing->execute([$workspaceId,$label]);
        $bundleId = $existing->fetchColumn();
        if (!$bundleId) {
            $insert = $pdo->prepare("INSERT INTO release_bundles(workspace_id,version_label,manifest_schema_version,manifest,manifest_checksum,status,created_by_user_id) VALUES(?,?,?, ?,?,'approved',?)");
            $insert->execute([$workspaceId,$label,self::MANIFEST_SCHEMA,$manifestJson,$checksum,$actorUserId]);
            $bundleId = (int)$pdo->lastInsertId();
            self::registerManifestComponents($pdo,(int)$bundleId,$manifest,$actorUserId);
        }
        try {
            $pdo->prepare("INSERT INTO workspace_release_pointers(workspace_id,current_release_bundle_id,state,lock_version,updated_by_user_id) VALUES(?,?,'active',1,?)")
                ->execute([$workspaceId,(int)$bundleId,$actorUserId]);
            $pdo->prepare("INSERT INTO release_audit_events(workspace_id,actor_user_id,action_key,request_id,after_release_bundle_id,after_state,pointer_lock_version,reason) VALUES(?,?,'bootstrap',?,?,'active',1,'Initial repository release pointer')")
                ->execute([$workspaceId,$actorUserId,'bootstrap-'.$workspaceId,(int)$bundleId]);
        } catch (PDOException $exception) {
            if ((string)$exception->getCode() !== '23000') throw $exception;
        }
        $query->execute([$workspaceId]);
        $pointer = $query->fetch();
        if (!$pointer) throw new RuntimeException('release_pointer_bootstrap_failed');
        return self::decodePointer($pointer);
    }

    public static function snapshotForNewWork(PDO $pdo, int $workspaceId, int $actorUserId, string $operationKey, string $requestId, array $context = []): array
    {
        if (!preg_match('/^[a-z][a-z0-9_.:-]{2,79}$/',$operationKey) || !preg_match('/^[A-Za-z0-9][A-Za-z0-9._:-]{7,63}$/',$requestId)) throw new InvalidArgumentException('release_snapshot_identity');
        $replay = $pdo->prepare('SELECT release_snapshot_id,release_bundle_id,manifest_checksum,exact_manifest FROM release_snapshots WHERE workspace_id=? AND created_by_user_id=? AND operation_key=? AND request_id=?');
        $replay->execute([$workspaceId,$actorUserId,$operationKey,$requestId]);
        if ($prior=$replay->fetch()) return self::decodeSnapshot($prior,true);
        $pointer = self::ensureWorkspacePointer($pdo,$workspaceId,$actorUserId);
        if ($pointer['state'] !== 'active') throw new DomainException('release_paused');
        $manifest = $pointer['manifest'];
        $guidelineId = self::nullablePositiveInt($context['guideline_version_id'] ?? null);
        $manifest['guideline'] = $guidelineId
            ? ['availability'=>'recorded','components'=>[['key'=>'guideline-version','version'=>(string)$guidelineId,'checksum'=>null,'metadata'=>['guideline_version_id'=>$guidelineId]]]]
            : ['availability'=>'unavailable','reason'=>'No guideline version selected for this operation'];
        self::validateManifest($manifest);
        $json=self::canonicalJson($manifest); $checksum=hash('sha256',$json);
        $insert=$pdo->prepare("INSERT INTO release_snapshots(workspace_id,release_bundle_id,pointer_lock_version,manifest_schema_version,exact_manifest,manifest_checksum,project_id,video_id,guideline_version_id,created_by_user_id,operation_key,request_id) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)");
        $insert->execute([$workspaceId,$pointer['current_release_bundle_id'],$pointer['lock_version'],self::MANIFEST_SCHEMA,$json,$checksum,self::nullablePositiveInt($context['project_id']??null),self::nullablePositiveInt($context['video_id']??null),$guidelineId,$actorUserId,$operationKey,$requestId]);
        return ['release_snapshot_id'=>(int)$pdo->lastInsertId(),'release_bundle_id'=>$pointer['current_release_bundle_id'],'manifest_checksum'=>$checksum,'exact_manifest'=>$manifest,'idempotent_replay'=>false];
    }

    public static function promote(PDO $pdo, int $workspaceId, int $actorUserId, int $targetBundleId, int $expectedLockVersion, string $requestId, string $reason): array
    {
        return self::changePointer($pdo,$workspaceId,$actorUserId,'promote',$requestId,$expectedLockVersion,$reason,$targetBundleId);
    }

    public static function pause(PDO $pdo, int $workspaceId, int $actorUserId, int $expectedLockVersion, string $requestId, string $reason): array
    {
        return self::changePointer($pdo,$workspaceId,$actorUserId,'pause',$requestId,$expectedLockVersion,$reason,null);
    }

    public static function rollback(PDO $pdo, int $workspaceId, int $actorUserId, int $expectedLockVersion, string $requestId, string $reason): array
    {
        return self::changePointer($pdo,$workspaceId,$actorUserId,'rollback',$requestId,$expectedLockVersion,$reason,null);
    }

    public static function recover(PDO $pdo, int $workspaceId, int $actorUserId, int $expectedLockVersion, string $requestId, string $reason): array
    {
        return self::changePointer($pdo,$workspaceId,$actorUserId,'recover',$requestId,$expectedLockVersion,$reason,null);
    }

    public static function emitTelemetry(PDO $pdo, int $workspaceId, ?int $releaseSnapshotId, string $operationKey, string $eventKey, string $outcome, string $inputKey, array $dimensions, array $context = [], int $retentionDays = 30): int
    {
        if (!in_array($outcome,['success','failure','cancelled','info'],true)) throw new InvalidArgumentException('telemetry_outcome');
        $safe=self::sanitizeDimensions($dimensions);
        if ($releaseSnapshotId !== null) {
            $auth=$pdo->prepare('SELECT 1 FROM release_snapshots WHERE release_snapshot_id=? AND workspace_id=?');
            $auth->execute([$releaseSnapshotId,$workspaceId]);
            if (!$auth->fetchColumn()) throw new DomainException('context_mismatch');
        }
        $occurred=(new DateTimeImmutable('now',new DateTimeZone('UTC')))->format('Y-m-d H:i:s.v');
        $expiry=self::retentionExpiry($occurred,$retentionDays);
        $insert=$pdo->prepare("INSERT INTO telemetry_events(event_schema_version,workspace_id,release_snapshot_id,project_id,video_id,processing_job_id,generation_run_id,edit_version_id,render_job_id,operation_key,event_key,outcome,input_key_hash,error_code,duration_ms,safe_dimensions,retention_expires_at,occurred_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)");
        $insert->execute([self::EVENT_SCHEMA,$workspaceId,$releaseSnapshotId,self::nullablePositiveInt($context['project_id']??null),self::nullablePositiveInt($context['video_id']??null),self::nullablePositiveInt($context['processing_job_id']??null),self::nullablePositiveInt($context['generation_run_id']??null),self::nullablePositiveInt($context['edit_version_id']??null),self::nullablePositiveInt($context['render_job_id']??null),$operationKey,$eventKey,$outcome,hash('sha256',$inputKey),$safe['error_code']??null,$safe['duration_ms']??null,self::canonicalJson($safe),$expiry,$occurred]);
        return (int)$pdo->lastInsertId();
    }

    public static function evaluateRule(PDO $pdo, int $ruleId, int $actorUserId): array
    {
        $query=$pdo->prepare('SELECT mar.*,rb.release_bundle_id FROM monitoring_alert_rules mar LEFT JOIN workspace_release_pointers wrp ON wrp.workspace_id=mar.workspace_id LEFT JOIN release_bundles rb ON rb.release_bundle_id=wrp.current_release_bundle_id WHERE mar.monitoring_alert_rule_id=?');
        $query->execute([$ruleId]); $rule=$query->fetch();
        if (!$rule) throw new DomainException('not_found');
        self::authorize($pdo,(int)$rule['workspace_id'],$actorUserId,true);
        $events=$pdo->prepare('SELECT outcome,input_key_hash AS input_key,error_code FROM telemetry_events WHERE workspace_id=? AND operation_key=? AND event_key=? AND occurred_at >= DATE_SUB(UTC_TIMESTAMP(3),INTERVAL ? MINUTE)');
        $events->execute([(int)$rule['workspace_id'],$rule['operation_key'],$rule['event_key'],(int)$rule['window_minutes']]);
        $result=self::classifyAlert($events->fetchAll(),$rule);
        $evidence=['rule_version'=>$rule['rule_version'],'thresholds'=>['minimum_events'=>(int)$rule['minimum_events'],'minimum_distinct_inputs'=>(int)$rule['minimum_distinct_inputs'],'failure_rate_threshold'=>(float)$rule['failure_rate_threshold']]];
        $pdo->prepare('INSERT INTO monitoring_alerts(monitoring_alert_rule_id,workspace_id,release_bundle_id,classification,status,event_count,failure_count,distinct_input_count,failure_rate,window_started_at,window_ended_at,evidence) VALUES(?,?,?,?,?,?,?,?,?,DATE_SUB(UTC_TIMESTAMP(3),INTERVAL ? MINUTE),UTC_TIMESTAMP(3),?)')
            ->execute([$ruleId,(int)$rule['workspace_id'],$rule['release_bundle_id'],$result['classification'],$result['triggered']?'open':'resolved',$result['event_count'],$result['failure_count'],$result['distinct_input_count'],$result['failure_rate'],(int)$rule['window_minutes'],self::canonicalJson($evidence)]);
        return $result + ['monitoring_alert_id'=>(int)$pdo->lastInsertId()];
    }

    public static function dashboard(PDO $pdo, int $workspaceId, int $userId): array
    {
        self::authorize($pdo,$workspaceId,$userId,true);
        $pointer=self::ensureWorkspacePointer($pdo,$workspaceId,$userId);
        $bundles=$pdo->prepare('SELECT release_bundle_id,version_label,manifest_checksum,status,rollback_release_bundle_id,created_at FROM release_bundles WHERE workspace_id=? ORDER BY release_bundle_id DESC LIMIT 30');
        $bundles->execute([$workspaceId]);
        $alerts=$pdo->prepare('SELECT ma.monitoring_alert_id,ma.classification,ma.status,ma.event_count,ma.failure_count,ma.distinct_input_count,ma.failure_rate,ma.created_at,mar.rule_key,mar.rule_version FROM monitoring_alerts ma JOIN monitoring_alert_rules mar ON mar.monitoring_alert_rule_id=ma.monitoring_alert_rule_id WHERE ma.workspace_id=? ORDER BY ma.monitoring_alert_id DESC LIMIT 30');
        $alerts->execute([$workspaceId]);
        $audit=$pdo->prepare('SELECT rae.release_audit_event_id,rae.action_key,rae.before_release_bundle_id,rae.after_release_bundle_id,rae.before_state,rae.after_state,rae.pointer_lock_version,rae.reason,rae.created_at,u.display_name FROM release_audit_events rae JOIN users u ON u.user_id=rae.actor_user_id WHERE rae.workspace_id=? ORDER BY rae.release_audit_event_id DESC LIMIT 30');
        $audit->execute([$workspaceId]);
        return ['pointer'=>$pointer,'bundles'=>$bundles->fetchAll(),'alerts'=>$alerts->fetchAll(),'audit'=>$audit->fetchAll(),'can_manage'=>true,'reproducibility'=>['constraint'=>'Exact registered lineage is retained; GPU/runtime changes may prevent bitwise equivalence.']];
    }

    public static function purgeExpiredTelemetry(PDO $pdo, int $workspaceId, int $actorUserId): int
    {
        self::authorize($pdo,$workspaceId,$actorUserId,true);
        $delete=$pdo->prepare('DELETE FROM telemetry_events WHERE workspace_id=? AND retention_expires_at < UTC_TIMESTAMP(3)');
        $delete->execute([$workspaceId]); return $delete->rowCount();
    }

    private static function changePointer(PDO $pdo, int $workspaceId, int $actorUserId, string $action, string $requestId, int $expectedLock, string $reason, ?int $targetBundleId): array
    {
        self::authorize($pdo,$workspaceId,$actorUserId,true);
        if (!preg_match('/^[A-Za-z0-9][A-Za-z0-9._:-]{7,63}$/',$requestId)) throw new InvalidArgumentException('release_request_id');
        $reason=trim($reason); if ($reason==='' || mb_strlen($reason)>500) throw new InvalidArgumentException('release_reason');
        $replay=$pdo->prepare('SELECT after_release_bundle_id,after_state,pointer_lock_version FROM release_audit_events WHERE workspace_id=? AND actor_user_id=? AND action_key=? AND request_id=?');
        $replay->execute([$workspaceId,$actorUserId,$action,$requestId]);
        if($prior=$replay->fetch()) return ['current_release_bundle_id'=>(int)$prior['after_release_bundle_id'],'state'=>$prior['after_state'],'lock_version'=>(int)$prior['pointer_lock_version'],'idempotent_replay'=>true];
        self::ensureWorkspacePointer($pdo,$workspaceId,$actorUserId);
        $lock=$pdo->prepare('SELECT * FROM workspace_release_pointers WHERE workspace_id=? FOR UPDATE'); $lock->execute([$workspaceId]); $pointer=$lock->fetch();
        if(!$pointer || (int)$pointer['lock_version']!==$expectedLock) throw new DomainException('stale_release_pointer');
        $before=(int)$pointer['current_release_bundle_id']; $beforeState=(string)$pointer['state']; $after=$before; $afterState=$beforeState;
        if($action==='pause') $afterState='paused';
        elseif($action==='recover') $afterState='active';
        elseif($action==='rollback') {
            $target=$pdo->prepare('SELECT rollback_release_bundle_id FROM release_bundles WHERE release_bundle_id=? AND workspace_id=?'); $target->execute([$before,$workspaceId]);
            $after=(int)($target->fetchColumn() ?: 0);
            if($after<1) throw new DomainException('missing_rollback_target'); $afterState='active';
        } elseif($action==='promote') {
            if(!$targetBundleId) throw new DomainException('not_found');
            $target=$pdo->prepare("SELECT rollback_release_bundle_id,manifest FROM release_bundles WHERE release_bundle_id=? AND workspace_id=? AND status='approved'"); $target->execute([$targetBundleId,$workspaceId]); $bundle=$target->fetch();
            if(!$bundle) throw new DomainException('not_found');
            self::validateManifest(json_decode((string)$bundle['manifest'],true,64,JSON_THROW_ON_ERROR));
            if((int)$bundle['rollback_release_bundle_id']!==$before) throw new DomainException('missing_rollback_target');
            $missing=$pdo->prepare('SELECT COUNT(*) FROM release_bundle_components rbc JOIN release_component_versions rcv ON rcv.release_component_version_id=rbc.release_component_version_id WHERE rbc.release_bundle_id=? AND rcv.rollback_component_version_id IS NULL');
            $missing->execute([$targetBundleId]); if((int)$missing->fetchColumn()>0) throw new DomainException('missing_rollback_target');
            $after=$targetBundleId; $afterState='active';
        } else throw new InvalidArgumentException('release_action');
        $next=$expectedLock+1;
        $update=$pdo->prepare('UPDATE workspace_release_pointers SET current_release_bundle_id=?,previous_release_bundle_id=?,state=?,lock_version=?,updated_by_user_id=? WHERE workspace_id=? AND lock_version=?');
        $update->execute([$after,$after===$before?$pointer['previous_release_bundle_id']:$before,$afterState,$next,$actorUserId,$workspaceId,$expectedLock]);
        if($update->rowCount()!==1) throw new DomainException('stale_release_pointer');
        $pdo->prepare('INSERT INTO release_audit_events(workspace_id,actor_user_id,action_key,request_id,before_release_bundle_id,after_release_bundle_id,before_state,after_state,pointer_lock_version,reason) VALUES(?,?,?,?,?,?,?,?,?,?)')
            ->execute([$workspaceId,$actorUserId,$action,$requestId,$before,$after,$beforeState,$afterState,$next,$reason]);
        return ['current_release_bundle_id'=>$after,'previous_release_bundle_id'=>$after===$before?($pointer['previous_release_bundle_id']? (int)$pointer['previous_release_bundle_id']:null):$before,'state'=>$afterState,'lock_version'=>$next,'idempotent_replay'=>false];
    }

    private static function repositoryManifest(PDO $pdo): array
    {
        $models=[];
        foreach($pdo->query("SELECT m.model_key,v.ai_model_version_id,v.version_label,v.checksum_sha256 FROM ai_model_versions v JOIN ai_models m ON m.ai_model_id=v.ai_model_id WHERE v.status='production' ORDER BY m.model_key,v.ai_model_version_id")->fetchAll() as $row) {
            $models[]=['key'=>(string)$row['model_key'],'version'=>(string)$row['version_label'],'checksum'=>$row['checksum_sha256'],'metadata'=>['ai_model_version_id'=>(int)$row['ai_model_version_id']]];
        }
        $policies=[];
        foreach($pdo->query('SELECT sp.policy_key,pv.policy_version_id,pv.version_label,pv.schema_version FROM policy_versions pv JOIN system_policies sp ON sp.system_policy_id=pv.system_policy_id ORDER BY sp.policy_key,pv.policy_version_id')->fetchAll() as $row) {
            $policies[]=['key'=>(string)$row['policy_key'],'version'=>(string)$row['version_label'],'checksum'=>null,'metadata'=>['policy_version_id'=>(int)$row['policy_version_id'],'schema_version'=>$row['schema_version']]];
        }
        $dependencyPath=dirname(__DIR__,2).'/worker/requirements.txt';
        return [
            'model'=>$models?['availability'=>'recorded','components'=>$models]:['availability'=>'unavailable','reason'=>'No production model versions are registered'],
            'prompt'=>['availability'=>'unavailable','reason'=>'No immutable prompt registry exists for the current non-model workflow'],
            'schema'=>['availability'=>'recorded','components'=>[['key'=>'application-schema','version'=>'phase11','checksum'=>hash_file('sha256',dirname(__DIR__,2).'/database/schema.sql')?:null,'metadata'=>['context'=>'context-envelope.v1','candidate'=>'candidate-v1','edit'=>'edit-state.v1']]]],
            'policy'=>$policies?['availability'=>'recorded','components'=>$policies]:['availability'=>'unavailable','reason'=>'No policy version is registered'],
            'guideline'=>['availability'=>'unavailable','reason'=>'Guideline identity is resolved per operation'],
            'creative_library'=>['availability'=>'not_applicable','reason'=>'No creative-library asset is used by the current generation path'],
            'renderer'=>['availability'=>'unavailable','reason'=>'Renderer binary revision is not yet registered'],
            'dependency'=>is_file($dependencyPath)?['availability'=>'recorded','components'=>[['key'=>'python-requirements','version'=>'sha256:'.substr(hash_file('sha256',$dependencyPath),0,16),'checksum'=>hash_file('sha256',$dependencyPath),'metadata'=>[]]]]:['availability'=>'unavailable','reason'=>'Dependency lock is unavailable'],
            'hardware'=>['availability'=>'unavailable','reason'=>'No immutable hardware profile is available to the PHP request path'],
            'dataset'=>['availability'=>'not_applicable','reason'=>'No evaluation or training dataset is used for this request'],
        ];
    }

    private static function registerManifestComponents(PDO $pdo, int $bundleId, array $manifest, int $actorUserId): void
    {
        foreach($manifest as $slot=>$entry) {
            $components=$entry['availability']==='recorded'?$entry['components']:[['key'=>$slot.'-availability','version'=>$entry['availability'].':'.substr(hash('sha256',$entry['reason']),0,12),'checksum'=>null,'metadata'=>[],'reason'=>$entry['reason']]];
            foreach(array_values($components) as $index=>$component) {
                $key=(string)$component['key']; $type=in_array($slot,self::REQUIRED_SLOTS,true)?$slot:'configuration';
                $pdo->prepare('INSERT IGNORE INTO release_components(component_key,component_type,display_name) VALUES(?,?,?)')->execute([$key,$type,ucwords(str_replace(['-','_'],' ',$key))]);
                $componentId=$pdo->prepare('SELECT release_component_id FROM release_components WHERE component_key=?'); $componentId->execute([$key]); $componentId=(int)$componentId->fetchColumn();
                $availability=$entry['availability']; $reason=$availability==='recorded'?null:(string)$entry['reason'];
                $pdo->prepare("INSERT IGNORE INTO release_component_versions(release_component_id,version_label,availability,checksum_sha256,unavailable_reason,version_metadata,status,created_by_user_id) VALUES(?,?,?,?,?,?,'approved',?)")
                    ->execute([$componentId,(string)$component['version'],$availability,$component['checksum']??null,$reason,self::canonicalJson($component['metadata']??[]),$actorUserId]);
                $version=$pdo->prepare('SELECT release_component_version_id FROM release_component_versions WHERE release_component_id=? AND version_label=?'); $version->execute([$componentId,(string)$component['version']]);
                $pdo->prepare('INSERT INTO release_bundle_components(release_bundle_id,slot_key,sequence_no,release_component_version_id) VALUES(?,?,?,?)')->execute([$bundleId,$slot,$index+1,(int)$version->fetchColumn()]);
            }
        }
    }

    private static function decodePointer(array $row): array
    {
        return ['workspace_id'=>(int)$row['workspace_id'],'current_release_bundle_id'=>(int)$row['current_release_bundle_id'],'previous_release_bundle_id'=>$row['previous_release_bundle_id']===null?null:(int)$row['previous_release_bundle_id'],'state'=>(string)$row['state'],'lock_version'=>(int)$row['lock_version'],'version_label'=>(string)$row['version_label'],'manifest_schema_version'=>(string)$row['manifest_schema_version'],'manifest'=>json_decode((string)$row['manifest'],true,64,JSON_THROW_ON_ERROR),'manifest_checksum'=>(string)$row['manifest_checksum'],'rollback_release_bundle_id'=>$row['rollback_release_bundle_id']===null?null:(int)$row['rollback_release_bundle_id']];
    }

    private static function decodeSnapshot(array $row, bool $replay): array
    {
        return ['release_snapshot_id'=>(int)$row['release_snapshot_id'],'release_bundle_id'=>(int)$row['release_bundle_id'],'manifest_checksum'=>(string)$row['manifest_checksum'],'exact_manifest'=>json_decode((string)$row['exact_manifest'],true,64,JSON_THROW_ON_ERROR),'idempotent_replay'=>$replay];
    }

    private static function nullablePositiveInt(mixed $value): ?int
    {
        if($value===null || $value==='') return null; $number=filter_var($value,FILTER_VALIDATE_INT); return $number && $number>0?(int)$number:null;
    }

    private static function canonicalJson(mixed $value): string
    {
        $normalize=static function(mixed $item) use (&$normalize): mixed { if(!is_array($item)) return $item; if(!array_is_list($item)) { ksort($item,SORT_STRING); foreach($item as $key=>$child) $item[$key]=$normalize($child); return $item; } return array_map($normalize,$item); };
        return json_encode($normalize($value),JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE);
    }
}
