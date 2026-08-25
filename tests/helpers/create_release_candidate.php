<?php
declare(strict_types=1);
require_once dirname(__DIR__,2).'/web/src/bootstrap.php';

[$script,$workspaceRaw,$userRaw,$labelRaw]=$argv+[null,null,null,null];
$workspaceId=filter_var($workspaceRaw,FILTER_VALIDATE_INT); $userId=filter_var($userRaw,FILTER_VALIDATE_INT); $label=trim((string)$labelRaw);
if(!$workspaceId || !$userId || !preg_match('/^[A-Za-z0-9][A-Za-z0-9._:-]{7,120}$/',$label)){fwrite(STDERR,"invalid fixture identity\n");exit(2);}
$pdo=Database::connection(); $pdo->beginTransaction();
try {
    $baseline=ReleaseService::ensureWorkspacePointer($pdo,(int)$workspaceId,(int)$userId);
    $manifestJson=json_encode($baseline['manifest'],JSON_THROW_ON_ERROR|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE);
    $insert=$pdo->prepare("INSERT INTO release_bundles(workspace_id,version_label,manifest_schema_version,manifest,manifest_checksum,status,rollback_release_bundle_id,created_by_user_id) VALUES(?,?,'release-manifest.v1',?,?, 'approved',?,?)");
    $insert->execute([(int)$workspaceId,$label,$manifestJson,hash('sha256',$manifestJson),$baseline['current_release_bundle_id'],(int)$userId]); $bundleId=(int)$pdo->lastInsertId();
    $source=$pdo->prepare('SELECT rbc.slot_key,rbc.sequence_no,rcv.* FROM release_bundle_components rbc JOIN release_component_versions rcv ON rcv.release_component_version_id=rbc.release_component_version_id WHERE rbc.release_bundle_id=? ORDER BY rbc.slot_key,rbc.sequence_no');
    $source->execute([$baseline['current_release_bundle_id']]);
    foreach($source->fetchAll() as $row){
        $version=$pdo->prepare("INSERT INTO release_component_versions(release_component_id,version_label,availability,checksum_sha256,unavailable_reason,version_metadata,status,rollback_component_version_id,created_by_user_id) VALUES(?,?,?,?,?,?,'approved',?,?)");
        $version->execute([(int)$row['release_component_id'],$row['version_label'].'-'.$label,$row['availability'],$row['checksum_sha256'],$row['unavailable_reason'],$row['version_metadata'],(int)$row['release_component_version_id'],(int)$userId]);
        $pdo->prepare('INSERT INTO release_bundle_components(release_bundle_id,slot_key,sequence_no,release_component_version_id) VALUES(?,?,?,?)')->execute([$bundleId,$row['slot_key'],(int)$row['sequence_no'],(int)$pdo->lastInsertId()]);
    }
    $pdo->commit(); echo json_encode(['release_bundle_id'=>$bundleId,'rollback_release_bundle_id'=>$baseline['current_release_bundle_id']],JSON_THROW_ON_ERROR);
}catch(Throwable $e){if($pdo->inTransaction())$pdo->rollBack();fwrite(STDERR,$e->getMessage().PHP_EOL);exit(1);}
