<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';

$pdo=Database::connection(); $checks=[];
$check=static function(string $name,bool $pass,string $detail='')use(&$checks):void{$checks[]=$pass;fwrite($pass?STDOUT:STDERR,($pass?'PASS ':'FAIL ').$name.($detail!==''?" · {$detail}":'').PHP_EOL);};
$scalar=static fn(string $sql):int=>(int)$pdo->query($sql)->fetchColumn();
$requiredTables=['release_components','release_component_versions','release_bundles','release_bundle_components','workspace_release_pointers','release_snapshots','release_audit_events','telemetry_events','monitoring_alert_rules','monitoring_alerts'];
$tableCount=$scalar("SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('".implode("','",$requiredTables)."')");
$check('all F48 stores exist',$tableCount===count($requiredTables),"tables={$tableCount}");
$columns=$scalar("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND COLUMN_NAME='release_snapshot_id' AND TABLE_NAME IN ('processing_jobs','generation_runs','edit_versions','render_jobs')");
$check('jobs runs edits and renders accept immutable lineage',$columns===4,"columns={$columns}");

$owner=$pdo->query("SELECT wm.workspace_id,wm.user_id FROM workspace_members wm JOIN roles r ON r.role_id=wm.role_id WHERE r.role_key='owner' ORDER BY wm.workspace_id LIMIT 1")->fetch();
if(!$owner) throw new RuntimeException('Owner fixture missing.');
$workspaceId=(int)$owner['workspace_id']; $ownerId=(int)$owner['user_id']; $stamp=(string)round(microtime(true)*1000);
$pdo->beginTransaction();
try {
    $baseline=ReleaseService::ensureWorkspacePointer($pdo,$workspaceId,$ownerId);
    $check('baseline pointer is authorized active and version-complete',$baseline['state']==='active' && ReleaseService::validateManifest($baseline['manifest']));
    $before=ReleaseService::snapshotForNewWork($pdo,$workspaceId,$ownerId,'component-test','f48-before-'.$stamp);
    $beforeReplay=ReleaseService::snapshotForNewWork($pdo,$workspaceId,$ownerId,'component-test','f48-before-'.$stamp);
    $check('snapshot creation is idempotent',$beforeReplay['idempotent_replay'] && $beforeReplay['release_snapshot_id']===$before['release_snapshot_id']);

    $manifestJson=json_encode($baseline['manifest'],JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE);
    $bundle=$pdo->prepare("INSERT INTO release_bundles(workspace_id,version_label,manifest_schema_version,manifest,manifest_checksum,status,rollback_release_bundle_id,created_by_user_id) VALUES(?,?,'release-manifest.v1',?,?, 'approved',?,?)");
    $bundle->execute([$workspaceId,'component-challenger-'.$stamp,$manifestJson,hash('sha256',$manifestJson),$baseline['current_release_bundle_id'],$ownerId]);
    $candidateBundle=(int)$pdo->lastInsertId();
    $source=$pdo->prepare('SELECT rbc.slot_key,rbc.sequence_no,rcv.* FROM release_bundle_components rbc JOIN release_component_versions rcv ON rcv.release_component_version_id=rbc.release_component_version_id WHERE rbc.release_bundle_id=? ORDER BY rbc.slot_key,rbc.sequence_no');
    $source->execute([$baseline['current_release_bundle_id']]);
    foreach($source->fetchAll() as $row) {
        $insert=$pdo->prepare("INSERT INTO release_component_versions(release_component_id,version_label,availability,checksum_sha256,unavailable_reason,version_metadata,status,rollback_component_version_id,created_by_user_id) VALUES(?,?,?,?,?,?,'approved',?,?)");
        $insert->execute([(int)$row['release_component_id'],$row['version_label'].'-candidate-'.$stamp,$row['availability'],$row['checksum_sha256'],$row['unavailable_reason'],$row['version_metadata'],(int)$row['release_component_version_id'],$ownerId]);
        $pdo->prepare('INSERT INTO release_bundle_components(release_bundle_id,slot_key,sequence_no,release_component_version_id) VALUES(?,?,?,?)')->execute([$candidateBundle,$row['slot_key'],(int)$row['sequence_no'],(int)$pdo->lastInsertId()]);
    }
    $promoted=ReleaseService::promote($pdo,$workspaceId,$ownerId,$candidateBundle,$baseline['lock_version'],'f48-promote-'.$stamp,'Component test promotion with explicit rollback');
    $promoteReplay=ReleaseService::promote($pdo,$workspaceId,$ownerId,$candidateBundle,$baseline['lock_version'],'f48-promote-'.$stamp,'Component test promotion with explicit rollback');
    $check('promotion is pointer-locked idempotent and audited',$promoted['current_release_bundle_id']===$candidateBundle && $promoteReplay['idempotent_replay']);
    $during=ReleaseService::snapshotForNewWork($pdo,$workspaceId,$ownerId,'component-test','f48-during-'.$stamp);
    $check('new work uses challenger while old snapshot is unchanged',$during['release_bundle_id']===$candidateBundle && $before['release_bundle_id']===$baseline['current_release_bundle_id']);

    $paused=ReleaseService::pause($pdo,$workspaceId,$ownerId,$promoted['lock_version'],'f48-pause-'.$stamp,'Pause fixture');
    $blocked=false; try{ ReleaseService::snapshotForNewWork($pdo,$workspaceId,$ownerId,'component-test','f48-blocked-'.$stamp); }catch(DomainException $e){$blocked=$e->getMessage()==='release_paused';}
    $recovered=ReleaseService::recover($pdo,$workspaceId,$ownerId,$paused['lock_version'],'f48-recover-'.$stamp,'Recovery fixture');
    $check('pause blocks only new work and recovery is explicit',$blocked && $paused['state']==='paused' && $recovered['state']==='active');
    $rolled=ReleaseService::rollback($pdo,$workspaceId,$ownerId,$recovered['lock_version'],'f48-rollback-'.$stamp,'Rollback fixture');
    $after=ReleaseService::snapshotForNewWork($pdo,$workspaceId,$ownerId,'component-test','f48-after-'.$stamp);
    $check('rollback restores prior approved path for new work',$rolled['current_release_bundle_id']===$baseline['current_release_bundle_id'] && $after['release_bundle_id']===$baseline['current_release_bundle_id']);
    $check('pre-rollback snapshots retain original lineage',$during['release_bundle_id']===$candidateBundle && $before['release_bundle_id']===$baseline['current_release_bundle_id']);

    $immutable=false; try{$pdo->exec('UPDATE release_snapshots SET operation_key=operation_key WHERE release_snapshot_id='.(int)$during['release_snapshot_id']);}catch(PDOException $e){$immutable=str_contains(strtolower($e->getMessage()),'immutable');}
    $check('database blocks release snapshot rewrites',$immutable);
    $stale=false; try{ReleaseService::pause($pdo,$workspaceId,$ownerId,$baseline['lock_version'],'f48-stale-'.$stamp,'Stale fixture');}catch(DomainException $e){$stale=$e->getMessage()==='stale_release_pointer';}
    $check('stale release pointer cannot overwrite',$stale);

    $viewerRole=(int)$pdo->query("SELECT role_id FROM roles WHERE role_key='viewer'")->fetchColumn();
    $pdo->prepare('INSERT INTO users(email,password_hash,display_name) VALUES(?,?,?)')->execute(['f48-viewer-'.$stamp.'@takeclipps.test',password_hash('fixture',PASSWORD_DEFAULT),'F48 Viewer']); $viewerId=(int)$pdo->lastInsertId();
    $pdo->prepare('INSERT INTO workspace_members(workspace_id,user_id,role_id) VALUES(?,?,?)')->execute([$workspaceId,$viewerId,$viewerRole]);
    $denied=false; try{ReleaseService::dashboard($pdo,$workspaceId,$viewerId);}catch(DomainException $e){$denied=$e->getMessage()==='forbidden';}
    $check('unauthorized member cannot view or mutate release controls',$denied);

    $rule=$pdo->prepare("INSERT INTO monitoring_alert_rules(workspace_id,rule_key,operation_key,event_key,window_minutes,minimum_events,minimum_distinct_inputs,failure_rate_threshold,created_by_user_id) VALUES(?,'renderer-systemic-test','render','completed',10,4,3,.5,?)");
    $rule->execute([$workspaceId,$ownerId]); $ruleId=(int)$pdo->lastInsertId();
    foreach([['a','failure'],['b','failure'],['c','failure'],['d','success']] as [$input,$outcome]) ReleaseService::emitTelemetry($pdo,$workspaceId,$after['release_snapshot_id'],'render','completed',$outcome,$input,['operation'=>'render','stage'=>'complete','status'=>$outcome]);
    $alert=ReleaseService::evaluateRule($pdo,$ruleId,$ownerId);
    $check('multi-input threshold becomes systemic',$alert['triggered'] && $alert['classification']==='systemic' && $alert['distinct_input_count']===3);
    $sensitive=false; try{ReleaseService::emitTelemetry($pdo,$workspaceId,$after['release_snapshot_id'],'render','completed','failure','private',['transcript'=>'secret']);}catch(DomainException $e){$sensitive=$e->getMessage()==='sensitive_dimension';}
    $check('sensitive source content cannot enter telemetry',$sensitive);
    $auditCount=$scalar("SELECT COUNT(*) FROM release_audit_events WHERE workspace_id={$workspaceId} AND action_key IN ('promote','pause','recover','rollback')");
    $check('every control operation has immutable audit evidence',$auditCount>=4,"audit={$auditCount}");
} finally { if($pdo->inTransaction()) $pdo->rollBack(); }

$check('phase11 migration recorded once',$scalar("SELECT COUNT(*) FROM schema_migrations WHERE migration_name='20260824_phase11_monitoring_rollback.sql'")===1);
$failed=count(array_filter($checks,static fn(bool $ok):bool=>!$ok));
printf("%d/%d release-monitoring database component checks passed\n",count($checks)-$failed,count($checks)); exit($failed?1:0);
