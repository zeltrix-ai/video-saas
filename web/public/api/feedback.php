<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

Http::requireMethod('POST');
currentUserId();
Auth::requireCsrf();
$body = Http::body();
$projectId = filter_var($body['project_id'] ?? null, FILTER_VALIDATE_INT);
$candidateId = filter_var($body['clip_candidate_id'] ?? null, FILTER_VALIDATE_INT);
$clientEventId = Http::text($body, 'client_event_id', 36);
$feedbackType = Http::text($body, 'feedback_type', 48);
$action = Http::text($body, 'action', 32);
$allowedActions = ['viewed','selected','liked','disliked','rejected','exported'];
if (!$projectId || !$candidateId || !in_array($action, $allowedActions, true)) {
    Http::json(['error' => 'validation_error'], 422);
}

$pdo = Database::connection();
$pdo->beginTransaction();
try {
    $access = $pdo->prepare(
        'SELECT p.workspace_id,c.duration_ms,ch.hook_family_id,c.title,ch.hook_text FROM projects p
         INNER JOIN workspace_members wm ON wm.workspace_id = p.workspace_id
         INNER JOIN generation_runs gr ON gr.project_id=p.project_id
         INNER JOIN clip_candidates c ON c.generation_run_id=gr.generation_run_id AND c.clip_candidate_id=:candidate_id
         LEFT JOIN candidate_hooks ch ON ch.clip_candidate_id=c.clip_candidate_id AND ch.is_selected=TRUE
         WHERE p.project_id = :project_id AND wm.user_id = :user_id'
    );
    $access->execute(['project_id' => $projectId, 'candidate_id' => $candidateId, 'user_id' => currentUserId()]);
    $candidate = $access->fetch();
    if (!$candidate) Http::json(['error' => 'forbidden'], 403);

    $type = $pdo->prepare('SELECT feedback_type_id FROM feedback_types WHERE type_key = :type_key');
    $type->execute(['type_key' => $feedbackType]);
    $typeId = $type->fetchColumn();
    if (!$typeId) Http::json(['error' => 'validation_error', 'field' => 'feedback_type'], 422);

    $event = $pdo->prepare(
        'INSERT INTO feedback_events (user_id, project_id, feedback_type_id, source_surface, client_event_id, note_text, occurred_at)
         VALUES (:user_id, :project_id, :type_id, :surface, :client_event_id, :note, UTC_TIMESTAMP(3))'
    );
    $event->execute([
        'user_id' => currentUserId(), 'project_id' => $projectId, 'type_id' => $typeId,
        'surface' => Http::text($body, 'source_surface', 64, false) ?? 'candidate_results',
        'client_event_id' => $clientEventId, 'note' => Http::text($body, 'note', 2000, false)
    ]);
    $feedbackId = (int)$pdo->lastInsertId();
    $target = $pdo->prepare('INSERT INTO candidate_feedback (feedback_event_id, clip_candidate_id, action) VALUES (:feedback_id, :candidate_id, :action)');
    $target->execute(['feedback_id' => $feedbackId, 'candidate_id' => $candidateId, 'action' => $action]);

    $preferenceType = $pdo->query("SELECT preference_type_id FROM preference_types WHERE preference_key='clip_duration'")->fetchColumn();
    $currentPreference = $pdo->prepare('SELECT confidence FROM user_preferences WHERE user_id=? AND preference_type_id=? AND niche_id IS NULL AND effective_to IS NULL ORDER BY user_preference_id DESC LIMIT 1');
    $currentPreference->execute([currentUserId(), $preferenceType]);
    $previousConfidence = $currentPreference->fetchColumn();
    $pdo->prepare('UPDATE user_preferences SET effective_to=UTC_TIMESTAMP(3) WHERE user_id=? AND preference_type_id=? AND niche_id IS NULL AND effective_to IS NULL')->execute([currentUserId(), $preferenceType]);
    $positive = in_array($action, ['selected','liked','exported'], true);
    $confidence = min(0.95, ($previousConfidence !== false ? (float)$previousConfidence : 0.35) + 0.08);
    $preferenceValue = json_encode(['target_ms'=>(int)$candidate['duration_ms'],'polarity'=>$positive ? 'positive' : 'negative'], JSON_THROW_ON_ERROR);
    $pdo->prepare('INSERT INTO user_preferences(user_id,preference_type_id,niche_id,source_feedback_event_id,preference_value,confidence) VALUES(?,?,NULL,?,?,?)')->execute([currentUserId(),$preferenceType,$feedbackId,$preferenceValue,$confidence]);

    $consent = $pdo->prepare('SELECT training_consent_id,consent_scope,decision FROM training_consents WHERE workspace_id=? AND user_id=? ORDER BY decided_at DESC LIMIT 1');
    $consent->execute([$candidate['workspace_id'], currentUserId()]);
    $consentRow = $consent->fetch();
    $sharedTrainingQueued = false;
    if ($consentRow && $consentRow['decision'] === 'granted') {
        $pdo->prepare("INSERT INTO data_provenance(feedback_event_id,training_consent_id,collection_purpose,retention_until,contains_personal_data,redaction_status) VALUES(?,?, 'Improve grounded clip ranking',DATE_ADD(UTC_TIMESTAMP(3),INTERVAL 365 DAY),FALSE,'complete')")->execute([$feedbackId,$consentRow['training_consent_id']]);
        $provenanceId = (int)$pdo->lastInsertId();
        $input = ['candidate_id'=>$candidateId,'project_id'=>$projectId,'duration_ms'=>(int)$candidate['duration_ms'],'action'=>$action];
        if ($consentRow['consent_scope'] !== 'feedback_only') {
            $input['title'] = $candidate['title'];
            $input['hook_text'] = $candidate['hook_text'];
        }
        $output = ['preference_target'=>$positive ? 1 : 0];
        $pdo->prepare("INSERT INTO training_examples(feedback_event_id,data_provenance_id,task_type,input_schema_version,input_payload,output_payload,quality_status) VALUES(?,?,'ranking','ranking-feedback-v1',?,?,'pending')")->execute([$feedbackId,$provenanceId,json_encode($input,JSON_THROW_ON_ERROR),json_encode($output,JSON_THROW_ON_ERROR)]);
        $exampleId = (int)$pdo->lastInsertId();
        $pdo->prepare("INSERT INTO training_labels(training_example_id,label_key,label_value,label_source,confidence) VALUES(?,'preference_target',?,'explicit_user_rating',?)")->execute([$exampleId,json_encode($positive ? 1 : 0),$confidence]);
        $sharedTrainingQueued = true;
    }
    $pdo->commit();
    Http::json(['feedback_event_id' => $feedbackId, 'personalization_updated' => true, 'shared_training_queued' => $sharedTrainingQueued], 201);
} catch (PDOException $exception) {
    if ($pdo->inTransaction()) $pdo->rollBack();
    if ($exception->getCode() === '23000') Http::json(['error' => 'duplicate_event'], 409);
    throw $exception;
}
