<?php
declare(strict_types=1);

final class VideoContext
{
    public static function resolve(PDO $pdo, int $userId, ?int $projectId, ?int $videoId, bool $allowSingleVideoFallback = true): array
    {
        if ($videoId !== null && $videoId > 0) {
            $statement = $pdo->prepare(
                'SELECT pv.video_id,pv.project_id,pv.media_asset_id,pv.name,pv.sort_order,pv.clip_count_mode,pv.requested_clip_count,pv.status,
                        p.workspace_id,p.name AS project_name,ma.original_filename,ma.storage_key,ma.duration_ms
                 FROM project_videos pv
                 INNER JOIN projects p ON p.project_id=pv.project_id AND p.archived_at IS NULL
                 INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id
                 INNER JOIN media_assets ma ON ma.media_asset_id=pv.media_asset_id AND ma.deleted_at IS NULL
                 WHERE pv.video_id=? AND wm.user_id=? AND pv.archived_at IS NULL'
            );
            $statement->execute([$videoId, $userId]);
            $video = $statement->fetch();
            if (!$video) Http::json(['error' => 'not_found'], 404);
            if ($projectId !== null && $projectId > 0 && (int)$video['project_id'] !== $projectId) {
                Http::json(['error' => 'context_mismatch', 'message' => 'The selected video does not belong to this project.'], 409);
            }
            return self::cast($video);
        }

        if (!$projectId) Http::json(['error' => 'validation_error', 'field' => 'video_id'], 422);
        $statement = $pdo->prepare(
            'SELECT pv.video_id,pv.project_id,pv.media_asset_id,pv.name,pv.sort_order,pv.clip_count_mode,pv.requested_clip_count,pv.status,
                    p.workspace_id,p.name AS project_name,ma.original_filename,ma.storage_key,ma.duration_ms
             FROM project_videos pv
             INNER JOIN projects p ON p.project_id=pv.project_id AND p.archived_at IS NULL
             INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id
             INNER JOIN media_assets ma ON ma.media_asset_id=pv.media_asset_id AND ma.deleted_at IS NULL
             WHERE pv.project_id=? AND wm.user_id=? AND pv.archived_at IS NULL
             ORDER BY pv.sort_order,pv.video_id LIMIT 2'
        );
        $statement->execute([$projectId, $userId]);
        $videos = $statement->fetchAll();
        if (!$videos) {
            $project = $pdo->prepare('SELECT 1 FROM projects p INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL');
            $project->execute([$projectId, $userId]);
            if ($project->fetchColumn()) Http::json(['error' => 'validation_error', 'field' => 'video_id', 'message' => 'Project has no source video.'], 422);
            Http::json(['error' => 'not_found'], 404);
        }
        if (!$allowSingleVideoFallback || count($videos) !== 1) {
            Http::json(['error' => 'video_selection_required', 'field' => 'video_id', 'message' => 'Select the exact video before continuing.'], 422);
        }
        return self::cast($videos[0]);
    }

    public static function envelope(array $video, int $userId, ?int $candidateId = null, ?int $editVersionId = null, ?string $requestId = null): array
    {
        return [
            'schema_version' => 'context-envelope.v1',
            'request_id' => $requestId,
            'user_id' => $userId,
            'workspace_id' => (int)$video['workspace_id'],
            'project_id' => (int)$video['project_id'],
            'video_id' => (int)$video['video_id'],
            'media_asset_id' => (int)$video['media_asset_id'],
            'clip_candidate_id' => $candidateId,
            'edit_version_id' => $editVersionId,
        ];
    }

    public static function requestId(mixed $value): string
    {
        $requestId = trim((string)$value);
        if ($requestId === '') return bin2hex(random_bytes(16));
        if (!preg_match('/^[A-Za-z0-9][A-Za-z0-9._:-]{7,63}$/', $requestId)) {
            Http::json(['error' => 'validation_error', 'field' => 'request_id'], 422);
        }
        return $requestId;
    }

    private static function cast(array $video): array
    {
        foreach (['video_id','project_id','media_asset_id','workspace_id','sort_order','requested_clip_count','duration_ms'] as $key) {
            if (array_key_exists($key, $video) && $video[$key] !== null) $video[$key] = (int)$video[$key];
        }
        return $video;
    }
}
