<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$body = $method === 'POST' ? Http::body() : [];
$workspaceId = filter_var($body['workspace_id'] ?? ($_GET['workspace_id'] ?? null), FILTER_VALIDATE_INT);
$pdo = Database::connection();
if ($method === 'GET') {
    if (!$workspaceId) Http::json(['error'=>'validation_error','field'=>'workspace_id'],422);
    $latest = $pdo->prepare('SELECT consent_scope,decision,policy_version,decided_at FROM training_consents tc INNER JOIN workspace_members wm ON wm.workspace_id=tc.workspace_id WHERE tc.workspace_id=? AND tc.user_id=? AND wm.user_id=? ORDER BY tc.decided_at DESC LIMIT 1');
    $latest->execute([$workspaceId,currentUserId(),currentUserId()]);
    Http::json(['consent'=>$latest->fetch() ?: null]);
}
if ($method !== 'POST') { header('Allow: GET, POST'); Http::json(['error'=>'method_not_allowed'],405); }
currentUserId();
Auth::requireCsrf();
$decision = $body['decision'] ?? null;
$scope = $body['scope'] ?? 'feedback_and_derived_text';
if (!$workspaceId || !in_array($decision, ['granted','denied','withdrawn'], true) || !in_array($scope, ['feedback_only','feedback_and_derived_text','media_samples'], true)) {
    Http::json(['error' => 'validation_error'], 422);
}

$access = $pdo->prepare('SELECT 1 FROM workspace_members WHERE workspace_id = :workspace_id AND user_id = :user_id');
$access->execute(['workspace_id' => $workspaceId, 'user_id' => currentUserId()]);
if (!$access->fetchColumn()) Http::json(['error' => 'forbidden'], 403);

$previous = $pdo->prepare('SELECT training_consent_id FROM training_consents WHERE workspace_id = :workspace_id AND user_id = :user_id ORDER BY decided_at DESC LIMIT 1');
$previous->execute(['workspace_id' => $workspaceId, 'user_id' => currentUserId()]);
$previousId = $previous->fetchColumn() ?: null;
$insert = $pdo->prepare(
    'INSERT INTO training_consents (user_id, workspace_id, consent_scope, decision, policy_version, supersedes_consent_id)
     VALUES (:user_id, :workspace_id, :scope, :decision, :policy_version, :previous_id)'
);
$insert->execute(['user_id' => currentUserId(), 'workspace_id' => $workspaceId, 'scope' => $scope, 'decision' => $decision, 'policy_version' => '2026-08-23', 'previous_id' => $previousId]);
Http::json(['training_consent_id' => (int)$pdo->lastInsertId(), 'decision' => $decision], 201);
