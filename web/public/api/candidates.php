<?php
declare(strict_types=1);
require_once dirname(__DIR__, 2) . '/src/bootstrap.php';

Http::requireMethod('GET');
$projectId = filter_input(INPUT_GET, 'project_id', FILTER_VALIDATE_INT) ?: null;
$videoId = filter_input(INPUT_GET, 'video_id', FILTER_VALIDATE_INT) ?: null;
$pdo = Database::connection();
$video = VideoContext::resolve($pdo, currentUserId(), $projectId ? (int)$projectId : null, $videoId ? (int)$videoId : null);
$projectId = (int)$video['project_id'];
$videoId = (int)$video['video_id'];
$statement = $pdo->prepare(
    "SELECT c.clip_candidate_id, c.rank_no, c.title, c.summary, c.duration_ms, c.overall_score, c.status,
            h.hook_text, s.source_start_ms, s.source_end_ms,
            (SELECT ro2.media_asset_id FROM edits e2
             INNER JOIN edit_versions ev2 ON ev2.edit_id=e2.edit_id
             INNER JOIN render_jobs rj2 ON rj2.edit_version_id=ev2.edit_version_id AND rj2.status='succeeded'
             INNER JOIN render_outputs ro2 ON ro2.render_job_id=rj2.render_job_id AND ro2.output_kind IN ('video','preview')
             WHERE e2.clip_candidate_id=c.clip_candidate_id AND e2.video_id=gr.video_id ORDER BY ev2.version_no DESC,ro2.render_output_id DESC LIMIT 1) AS preview_asset_id,
            st.score_key, cs.score_value
     FROM clip_candidates c
     INNER JOIN generation_runs gr ON gr.generation_run_id = c.generation_run_id
     INNER JOIN projects p ON p.project_id = gr.project_id
     INNER JOIN workspace_members wm ON wm.workspace_id = p.workspace_id
     LEFT JOIN candidate_hooks h ON h.clip_candidate_id = c.clip_candidate_id AND h.is_selected = TRUE
     LEFT JOIN clip_source_segments s ON s.clip_candidate_id = c.clip_candidate_id AND s.sequence_no = 1
     LEFT JOIN candidate_scores cs ON cs.clip_candidate_id = c.clip_candidate_id
     LEFT JOIN score_types st ON st.score_type_id = cs.score_type_id
     WHERE gr.project_id = ? AND gr.video_id = ? AND wm.user_id = ? AND gr.status = 'succeeded'
       AND gr.generation_run_id = (SELECT MAX(gr2.generation_run_id) FROM generation_runs gr2 WHERE gr2.video_id = gr.video_id AND gr2.status = 'succeeded')
     ORDER BY c.rank_no, st.score_key"
);
$statement->execute([$projectId, $videoId, currentUserId()]);
$candidates = [];
foreach ($statement->fetchAll() as $row) {
    $id = (int)$row['clip_candidate_id'];
    if (!isset($candidates[$id])) {
        $candidates[$id] = [
            'clip_candidate_id' => $id,
            'project_id' => $projectId,
            'video_id' => $videoId,
            'rank_no' => (int)$row['rank_no'],
            'title' => $row['title'],
            'summary' => $row['summary'],
            'duration_ms' => (int)$row['duration_ms'],
            'overall_score' => (float)$row['overall_score'],
            'status' => $row['status'],
            'hook_text' => $row['hook_text'],
            'source_start_ms' => isset($row['source_start_ms']) ? (int)$row['source_start_ms'] : null,
            'source_end_ms' => isset($row['source_end_ms']) ? (int)$row['source_end_ms'] : null,
            'preview_url' => $row['preview_asset_id'] ? 'api/media.php?id=' . (int)$row['preview_asset_id'] : null,
            'scores' => [],
        ];
    }
    if ($row['score_key'] !== null) $candidates[$id]['scores'][$row['score_key']] = (float)$row['score_value'];
}
$preference = $pdo->prepare("SELECT up.preference_value,up.confidence FROM user_preferences up INNER JOIN preference_types pt ON pt.preference_type_id=up.preference_type_id WHERE up.user_id=? AND pt.preference_key='clip_duration' AND up.effective_to IS NULL ORDER BY up.effective_from DESC LIMIT 1");
$preference->execute([currentUserId()]);
$durationPreference = $preference->fetch();
foreach ($candidates as &$candidate) {
    $candidate['personalized_score'] = $candidate['overall_score'];
    if ($durationPreference) {
        $value = json_decode($durationPreference['preference_value'], true) ?: [];
        $target = (int)($value['target_ms'] ?? 0);
        if ($target > 0) {
            $closeness = max(0.0, 1.0 - abs($candidate['duration_ms'] - $target) / max(5000, $target));
            $direction = ($value['polarity'] ?? 'positive') === 'negative' ? -1.0 : 1.0;
            $candidate['personalized_score'] += $direction * $closeness * 5.0 * (float)$durationPreference['confidence'];
        }
    }
}
unset($candidate);
$candidateList = array_values($candidates);
usort($candidateList, static fn(array $a, array $b): int => $b['personalized_score'] <=> $a['personalized_score']);
Http::json(['project_id' => $projectId, 'video_id' => $videoId, 'context' => VideoContext::envelope($video, currentUserId()), 'personalization_applied' => (bool)$durationPreference, 'candidates' => $candidateList]);
