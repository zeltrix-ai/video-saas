<?php
declare(strict_types=1);
require_once dirname(__DIR__, 3) . '/src/bootstrap.php';

Http::requireMethod('POST');
$body = Http::body();
$email = mb_strtolower(Http::text($body, 'email', 254) ?? '');
$displayName = Http::text($body, 'display_name', 120) ?? '';
$password = (string)($body['password'] ?? '');
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) Http::json(['error' => 'validation_error', 'field' => 'email'], 422);
if (strlen($password) < 10 || strlen($password) > 1024) Http::json(['error' => 'validation_error', 'field' => 'password', 'message' => 'Use at least 10 characters.'], 422);

$pdo = Database::connection();
$pdo->beginTransaction();
try {
    $insert = $pdo->prepare('INSERT INTO users (email, password_hash, display_name) VALUES (?, ?, ?)');
    $insert->execute([$email, password_hash($password, PASSWORD_DEFAULT), $displayName]);
    $userId = (int)$pdo->lastInsertId();
    $pdo->prepare('INSERT INTO user_settings (user_id) VALUES (?)')->execute([$userId]);
    $slug = 'workspace-' . $userId . '-' . bin2hex(random_bytes(3));
    $pdo->prepare('INSERT INTO workspaces (name, slug, owner_user_id) VALUES (?, ?, ?)')->execute([$displayName . "'s workspace", $slug, $userId]);
    $workspaceId = (int)$pdo->lastInsertId();
    $roleId = (int)$pdo->query("SELECT role_id FROM roles WHERE role_key = 'owner'")->fetchColumn();
    $pdo->prepare('INSERT INTO workspace_members (workspace_id, user_id, role_id) VALUES (?, ?, ?)')->execute([$workspaceId, $userId, $roleId]);
    $pdo->commit();
    $session = Auth::createSession($userId);
    Http::json(['status' => 'registered', 'user_id' => $userId, 'workspace_id' => $workspaceId] + $session, 201);
} catch (PDOException $exception) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if ($exception->getCode() === '23000') Http::json(['error' => 'email_exists', 'message' => 'An account already uses this email.'], 409);
    throw $exception;
}
