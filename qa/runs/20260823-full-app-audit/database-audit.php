<?php
declare(strict_types=1);

require_once dirname(__DIR__, 3) . '/web/src/bootstrap.php';

$pdo = Database::connection();
$schema = (string)getenv('CLIP_DB_NAME');
$summary = [
    'schema' => $schema,
    'tables' => (int)$pdo->query("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_type='BASE TABLE'")->fetchColumn(),
    'foreign_keys' => (int)$pdo->query("SELECT COUNT(*) FROM information_schema.referential_constraints WHERE constraint_schema=DATABASE()")->fetchColumn(),
    'orphan_checks' => [],
];

$foreignKeys = $pdo->query(
    "SELECT constraint_name,table_name,column_name,referenced_table_name,referenced_column_name
     FROM information_schema.key_column_usage
     WHERE table_schema=DATABASE() AND referenced_table_name IS NOT NULL
     ORDER BY table_name,constraint_name,ordinal_position"
)->fetchAll();

$orphanTotal = 0;
foreach ($foreignKeys as $foreignKey) {
    foreach (['table_name','column_name','referenced_table_name','referenced_column_name'] as $key) {
        if (!preg_match('/^[A-Za-z0-9_]+$/', (string)$foreignKey[$key])) {
            throw new RuntimeException('Unsafe information_schema identifier.');
        }
    }
    $sql = sprintf(
        'SELECT COUNT(*) FROM `%s` child LEFT JOIN `%s` parent ON parent.`%s`=child.`%s` WHERE child.`%s` IS NOT NULL AND parent.`%s` IS NULL',
        $foreignKey['table_name'],
        $foreignKey['referenced_table_name'],
        $foreignKey['referenced_column_name'],
        $foreignKey['column_name'],
        $foreignKey['column_name'],
        $foreignKey['referenced_column_name']
    );
    $count = (int)$pdo->query($sql)->fetchColumn();
    $orphanTotal += $count;
    if ($count > 0) {
        $summary['orphan_checks'][] = [
            'constraint' => $foreignKey['constraint_name'],
            'table' => $foreignKey['table_name'],
            'count' => $count,
        ];
    }
}
$summary['orphan_total'] = $orphanTotal;

$invalidPasswordHashes = 0;
foreach ($pdo->query('SELECT password_hash FROM users WHERE password_hash IS NOT NULL')->fetchAll(PDO::FETCH_COLUMN) as $hash) {
    $info = password_get_info((string)$hash);
    if (($info['algoName'] ?? 'unknown') === 'unknown') $invalidPasswordHashes++;
}
$summary['invalid_password_hashes'] = $invalidPasswordHashes;
$summary['invalid_session_ids'] = (int)$pdo->query("SELECT COUNT(*) FROM user_sessions WHERE session_id NOT REGEXP '^[a-f0-9]{64}$'")->fetchColumn();
$summary['duplicate_client_event_ids'] = (int)$pdo->query('SELECT COUNT(*) FROM (SELECT client_event_id FROM feedback_events GROUP BY client_event_id HAVING COUNT(*)>1) duplicated')->fetchColumn();
$summary['job_statuses'] = $pdo->query('SELECT js.status_key,COUNT(*) AS total FROM processing_jobs pj INNER JOIN job_statuses js ON js.job_status_id=pj.job_status_id GROUP BY js.status_key ORDER BY js.status_key')->fetchAll();
$summary['latest_audit_jobs'] = $pdo->query(
    "SELECT pj.processing_job_id,jt.type_key,js.status_key,pj.stage_key,pj.progress_percent,pj.error_code
     FROM processing_jobs pj INNER JOIN job_types jt ON jt.job_type_id=pj.job_type_id INNER JOIN job_statuses js ON js.job_status_id=pj.job_status_id
     WHERE pj.processing_job_id IN (17,18) ORDER BY pj.processing_job_id"
)->fetchAll();
$summary['audit_render'] = $pdo->query(
    "SELECT rj.render_job_id,rj.status,ro.media_asset_id,ro.output_kind,ma.mime_type,ma.byte_size,ma.duration_ms,ma.width_px,ma.height_px
     FROM render_jobs rj LEFT JOIN render_outputs ro ON ro.render_job_id=rj.render_job_id LEFT JOIN media_assets ma ON ma.media_asset_id=ro.media_asset_id
     WHERE rj.processing_job_id=18"
)->fetchAll();
$summary['training_loop'] = $pdo->query(
    "SELECT
       (SELECT COUNT(*) FROM feedback_events) AS feedback_events,
       (SELECT COUNT(*) FROM data_provenance) AS provenance_rows,
       (SELECT COUNT(*) FROM training_examples) AS training_examples,
       (SELECT COUNT(*) FROM training_labels) AS training_labels,
       (SELECT COUNT(*) FROM training_consents) AS consent_decisions"
)->fetch();

$missingFiles = [];
$assets = $pdo->query('SELECT media_asset_id,storage_key FROM media_assets WHERE deleted_at IS NULL')->fetchAll();
foreach ($assets as $asset) {
    if (!is_file(Storage::path((string)$asset['storage_key']))) {
        $missingFiles[] = (int)$asset['media_asset_id'];
    }
}
$summary['media_assets_checked'] = count($assets);
$summary['missing_media_asset_files'] = $missingFiles;

echo json_encode($summary, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES), PHP_EOL;
