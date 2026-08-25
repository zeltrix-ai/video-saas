<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

$pdo = Database::connection();
$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
if ($method === 'GET') {
    $statement = $pdo->prepare(
        'SELECT up.user_preference_id,pt.preference_key,pt.display_name,up.preference_value,up.confidence,up.effective_from
         FROM user_preferences up INNER JOIN preference_types pt ON pt.preference_type_id=up.preference_type_id
         WHERE up.user_id=? AND up.effective_to IS NULL ORDER BY up.confidence DESC,up.effective_from DESC'
    );
    $statement->execute([currentUserId()]);
    $preferences = [];
    foreach ($statement->fetchAll() as $row) {
        $row['preference_value'] = json_decode($row['preference_value'], true);
        $row['confidence'] = (float)$row['confidence'];
        $preferences[] = $row;
    }
    Http::json(['preferences'=>$preferences]);
}
if ($method === 'DELETE') {
    currentUserId();
    Auth::requireCsrf();
    $statement = $pdo->prepare('UPDATE user_preferences SET effective_to=UTC_TIMESTAMP(3) WHERE user_id=? AND effective_to IS NULL');
    $statement->execute([currentUserId()]);
    Http::json(['status'=>'reset','closed_preferences'=>$statement->rowCount()]);
}
header('Allow: GET, DELETE');
Http::json(['error'=>'method_not_allowed'],405);
