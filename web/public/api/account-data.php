<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';
Http::requireMethod('GET');$pdo=Database::connection();$userId=currentUserId();
$user=$pdo->prepare('SELECT user_id,email,display_name,locale,timezone,created_at FROM users WHERE user_id=?');$user->execute([$userId]);
$projects=$pdo->prepare('SELECT p.project_id,p.name,p.objective,p.target_platform,ps.status_key,p.created_at,p.updated_at FROM projects p INNER JOIN project_statuses ps ON ps.project_status_id=p.project_status_id INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE wm.user_id=?');$projects->execute([$userId]);
$preferences=$pdo->prepare('SELECT pt.preference_key,up.preference_value,up.confidence,up.effective_from,up.effective_to FROM user_preferences up INNER JOIN preference_types pt ON pt.preference_type_id=up.preference_type_id WHERE up.user_id=?');$preferences->execute([$userId]);
$consents=$pdo->prepare('SELECT consent_scope,decision,policy_version,decided_at FROM training_consents WHERE user_id=? ORDER BY decided_at');$consents->execute([$userId]);
Http::json(['generated_at'=>gmdate(DATE_ATOM),'user'=>$user->fetch(),'projects'=>$projects->fetchAll(),'preferences'=>$preferences->fetchAll(),'training_consents'=>$consents->fetchAll()]);
