<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

Http::requireMethod('GET');
$pdo = Database::connection();
$userId = currentUserId();
$projectId = filter_input(INPUT_GET, 'project_id', FILTER_VALIDATE_INT) ?: null;
$videoId = filter_input(INPUT_GET, 'video_id', FILTER_VALIDATE_INT) ?: null;
$candidateId = filter_input(INPUT_GET, 'clip_candidate_id', FILTER_VALIDATE_INT) ?: null;
$editVersionId = filter_input(INPUT_GET, 'edit_version_id', FILTER_VALIDATE_INT) ?: null;
$video = VideoContext::resolve($pdo, $userId, $projectId ? (int)$projectId : null, $videoId ? (int)$videoId : null);

if ($candidateId) {
    $candidate = $pdo->prepare('SELECT gr.video_id FROM clip_candidates c INNER JOIN generation_runs gr ON gr.generation_run_id=c.generation_run_id WHERE c.clip_candidate_id=?');
    $candidate->execute([(int)$candidateId]);
    if ((int)$candidate->fetchColumn() !== (int)$video['video_id']) Http::json(['error' => 'context_mismatch', 'message' => 'The clip is not part of the selected video.'], 409);
}
if ($editVersionId) {
    $edit = $pdo->prepare('SELECT e.video_id FROM edit_versions ev INNER JOIN edits e ON e.edit_id=ev.edit_id WHERE ev.edit_version_id=?');
    $edit->execute([(int)$editVersionId]);
    if ((int)$edit->fetchColumn() !== (int)$video['video_id']) Http::json(['error' => 'context_mismatch', 'message' => 'The edit is not part of the selected video.'], 409);
}

Http::json(['context' => VideoContext::envelope($video, $userId, $candidateId ? (int)$candidateId : null, $editVersionId ? (int)$editVersionId : null)]);
