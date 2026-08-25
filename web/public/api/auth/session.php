<?php
declare(strict_types=1);
require_once dirname(__DIR__, 3) . '/src/bootstrap.php';

Http::requireMethod('GET');
$userId = Auth::userId();
$session = null;
if ($userId === null && Auth::localModeEnabled()) {
    $userId = 1;
    $session = Auth::createSession($userId);
}
if ($userId === null) {
    Http::json(['error' => 'unauthorized', 'message' => 'Sign in to continue.'], 401);
}
$pdo = Database::connection();
$user = $pdo->prepare('SELECT user_id, email, display_name, locale, timezone FROM users WHERE user_id = ? AND deleted_at IS NULL');
$user->execute([$userId]);
$profile = $user->fetch();
if (!$profile) Http::json(['error' => 'unauthorized'], 401);
$workspace = $pdo->prepare(
    'SELECT w.workspace_id, w.name, w.slug, r.role_key FROM workspaces w
     INNER JOIN workspace_members wm ON wm.workspace_id = w.workspace_id
     INNER JOIN roles r ON r.role_id = wm.role_id WHERE wm.user_id = ? ORDER BY w.workspace_id LIMIT 1'
);
$workspace->execute([$userId]);
Http::json([
    'user' => $profile,
    'workspace' => $workspace->fetch() ?: null,
    'csrf_token' => $session['csrf_token'] ?? Auth::csrfForCurrentSession(),
    'local_mode' => Auth::localModeEnabled(),
]);
