<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$pdo = Database::connection();
$projectId = filter_var(($method === 'GET' ? ($_GET['project_id'] ?? null) : ($_POST['project_id'] ?? null)), FILTER_VALIDATE_INT);
if (!$projectId) Http::json(['error' => 'validation_error', 'field' => 'project_id'], 422);
$access = $pdo->prepare('SELECT p.workspace_id FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=?');
$access->execute([$projectId, currentUserId()]);
$workspaceId = $access->fetchColumn();
if (!$workspaceId) Http::json(['error' => 'not_found'], 404);

if ($method === 'GET') {
    $statement = $pdo->prepare(
        "SELECT ma.media_asset_id,ma.original_filename,ma.duration_ms,ma.mime_type,ma.created_at FROM project_assets pa
         INNER JOIN media_assets ma ON ma.media_asset_id=pa.media_asset_id
         INNER JOIN asset_roles ar ON ar.asset_role_id=pa.asset_role_id
         WHERE pa.project_id=? AND ar.role_key='music_bed' ORDER BY ma.created_at DESC"
    );
    $statement->execute([$projectId]);
    Http::json(['music_assets' => $statement->fetchAll()]);
}

if ($method === 'POST') {
    Auth::requireCsrf();
    if (!isset($_FILES['music']) || !is_array($_FILES['music'])) Http::json(['error' => 'validation_error', 'field' => 'music'], 422);
    $upload = $_FILES['music'];
    if (($upload['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) Http::json(['error' => 'upload_failed'], 422);
    $size = (int)($upload['size'] ?? 0);
    if ($size <= 0 || $size > 100 * 1024 * 1024) Http::json(['error' => 'validation_error', 'field' => 'music', 'message' => 'Audio must be no larger than 100 MB.'], 422);
    $temporaryPath = (string)$upload['tmp_name'];
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($temporaryPath) ?: 'application/octet-stream';
    $allowedMimes = ['audio/mpeg','audio/wav','audio/x-wav','audio/mp4','audio/aac','audio/ogg','application/ogg','application/octet-stream'];
    if (!in_array($mime, $allowedMimes, true)) Http::json(['error' => 'validation_error', 'field' => 'music', 'message' => 'Use MP3, WAV, M4A, AAC, or OGG audio.'], 422);
    $extension = strtolower(pathinfo((string)$upload['name'], PATHINFO_EXTENSION));
    if (!in_array($extension, ['mp3','wav','m4a','aac','ogg'], true)) $extension = 'mp3';
    $storageKey = 'music/' . gmdate('Y/m') . '/' . bin2hex(random_bytes(20)) . '.' . $extension;
    Storage::ensureDirectory(dirname($storageKey));
    $destination = Storage::path($storageKey);
    if (!move_uploaded_file($temporaryPath, $destination)) Http::json(['error' => 'upload_failed'], 500);
    try { $probe = MediaProbe::inspectAudio($destination); }
    catch (Throwable $exception) { @unlink($destination); Http::json(['error' => 'invalid_audio', 'message' => $exception->getMessage()], 422); }
    $pdo->beginTransaction();
    try {
        $kindId = (int)$pdo->query("SELECT asset_kind_id FROM asset_kinds WHERE kind_key='music'")->fetchColumn();
        $asset = $pdo->prepare('INSERT INTO media_assets(workspace_id,asset_kind_id,uploaded_by_user_id,original_filename,storage_key,mime_type,byte_size,sha256,duration_ms) VALUES(?,?,?,?,?,?,?,?,?)');
        $asset->execute([$workspaceId,$kindId,currentUserId(),mb_substr((string)$upload['name'],0,255),$storageKey,$mime,filesize($destination),hash_file('sha256',$destination),$probe['duration_ms']]);
        $assetId = (int)$pdo->lastInsertId();
        $roleId = (int)$pdo->query("SELECT asset_role_id FROM asset_roles WHERE role_key='music_bed'")->fetchColumn();
        $pdo->prepare('INSERT INTO project_assets(project_id,media_asset_id,asset_role_id) VALUES(?,?,?)')->execute([$projectId,$assetId,$roleId]);
        $pdo->prepare("INSERT INTO media_streams(media_asset_id,stream_index,stream_type,codec_name,sample_rate_hz,channel_count) VALUES(?,0,'audio',?,?,?)")->execute([$assetId,$probe['audio_codec'],$probe['sample_rate_hz'] ?: null,$probe['channel_count'] ?: null]);
        $pdo->commit();
        Http::json(['media_asset_id'=>$assetId,'duration_ms'=>$probe['duration_ms'],'original_filename'=>$upload['name']],201);
    } catch (Throwable $exception) {
        if ($pdo->inTransaction()) $pdo->rollBack();
        @unlink($destination);
        throw $exception;
    }
}

header('Allow: GET, POST');
Http::json(['error' => 'method_not_allowed'], 405);
