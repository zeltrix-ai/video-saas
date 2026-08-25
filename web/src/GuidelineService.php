<?php
declare(strict_types=1);

final class GuidelineService
{
    public const MANAGE_ROLES = ['owner','admin','editor'];

    public static function projectAccess(PDO $pdo, int $projectId, int $userId): array
    {
        $statement = $pdo->prepare(
            'SELECT p.project_id,p.workspace_id,r.role_key
             FROM projects p
             INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id
             INNER JOIN roles r ON r.role_id=wm.role_id
             WHERE p.project_id=? AND wm.user_id=? AND p.archived_at IS NULL'
        );
        $statement->execute([$projectId,$userId]);
        $access=$statement->fetch();
        if(!$access) Http::json(['error'=>'not_found'],404);
        $access['project_id']=(int)$access['project_id'];
        $access['workspace_id']=(int)$access['workspace_id'];
        $access['can_manage']=in_array($access['role_key'],self::MANAGE_ROLES,true);
        return $access;
    }

    public static function requireManage(array $access): void
    {
        if(!($access['can_manage'] ?? false)) Http::json(['error'=>'forbidden','message'=>'Your project role can view guidelines but cannot change them.'],403);
    }

    public static function versionPayload(array $row): array
    {
        foreach(['guideline_version_id','campaign_guideline_id','project_id','version_no','original_media_asset_id','byte_size','uploaded_by_user_id','selected_by_user_id','processing_job_id'] as $key) {
            if(array_key_exists($key,$row) && $row[$key]!==null) $row[$key]=(int)$row[$key];
        }
        $row['is_current']=((string)($row['status'] ?? '')==='current');
        $row['source_is_untrusted']=true;
        return $row;
    }

    public static function findRequest(PDO $pdo,int $userId,string $requestId): ?array
    {
        $statement=$pdo->prepare(
            'SELECT gir.*,gv.status AS version_status FROM guideline_ingest_requests gir
             LEFT JOIN guideline_versions gv ON gv.guideline_version_id=gir.guideline_version_id
             WHERE gir.requested_by_user_id=? AND gir.request_id=?'
        );
        $statement->execute([$userId,$requestId]);
        return $statement->fetch() ?: null;
    }
}
