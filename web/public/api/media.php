<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

Http::requireMethod('GET');
$assetId = filter_input(INPUT_GET, 'id', FILTER_VALIDATE_INT);
if (!$assetId) Http::json(['error' => 'validation_error', 'field' => 'id'], 422);
$pdo = Database::connection();
$statement = $pdo->prepare('SELECT ma.storage_key, ma.mime_type, ma.byte_size, ma.original_filename FROM media_assets ma INNER JOIN workspace_members wm ON wm.workspace_id = ma.workspace_id WHERE ma.media_asset_id = ? AND wm.user_id = ? AND ma.deleted_at IS NULL');
$statement->execute([$assetId, currentUserId()]);
$asset = $statement->fetch();
if (!$asset) Http::json(['error' => 'not_found'], 404);
$path = Storage::path($asset['storage_key']);
if (!is_file($path)) Http::json(['error' => 'not_found'], 404);

$size = filesize($path);
$start = 0;
$end = $size - 1;
$status = 200;
$range = $_SERVER['HTTP_RANGE'] ?? '';
if ($range !== '' && preg_match('/^bytes=(\d*)-(\d*)$/', $range, $matches)) {
    if ($matches[1] !== '') $start = min((int)$matches[1], $end);
    if ($matches[2] !== '') $end = min((int)$matches[2], $end);
    if ($end < $start) Http::json(['error' => 'invalid_range'], 416);
    $status = 206;
}
http_response_code($status);
header('Content-Type: ' . $asset['mime_type']);
header('Accept-Ranges: bytes');
header('Content-Length: ' . ($end - $start + 1));
header('Content-Disposition: inline; filename="' . rawurlencode($asset['original_filename']) . '"');
if ($status === 206) header("Content-Range: bytes {$start}-{$end}/{$size}");
$handle = fopen($path, 'rb');
fseek($handle, $start);
$remaining = $end - $start + 1;
while ($remaining > 0 && !feof($handle)) {
    $chunk = fread($handle, min(1024 * 1024, $remaining));
    if ($chunk === false) break;
    echo $chunk;
    $remaining -= strlen($chunk);
    flush();
}
fclose($handle);
