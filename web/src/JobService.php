<?php
declare(strict_types=1);

final class JobService
{
    private const MANAGE_ROLES = ['owner','admin','editor'];
    private const TERMINAL = ['succeeded','failed','cancelled','needs_review','dead_lettered'];

    public static function recordSubmission(PDO $pdo,int $jobId,int $userId,string $jobType):void
    {
        self::event($pdo,$jobId,'submitted',null,'queued',null,'queued',0.0,'user',(string)$userId,['job_type'=>$jobType,'idempotency_authority'=>'server']);
    }

    public static function snapshot(PDO $pdo, int $jobId, int $userId): ?array
    {
        $statement = $pdo->prepare(
            'SELECT j.processing_job_id,j.project_id,j.video_id,j.guideline_version_id,j.requested_by_user_id,j.request_id,
                    j.context_schema_version,j.policy_version,j.attempts,j.max_attempts,j.next_attempt_at,
                    j.checkpoint_schema_version,j.checkpoint_data,j.timeout_seconds,j.worker_id,j.lease_expires_at,j.heartbeat_at,
                    j.cancel_requested_at,j.cancel_requested_by_user_id,j.cancel_reason,j.cancelled_at,j.dead_lettered_at,
                    j.lock_version,j.stage_key,j.progress_percent,j.error_code,j.error_message,j.queued_at,j.started_at,j.completed_at,j.updated_at,
                    jt.type_key,js.status_key,wm.role_id,r.role_key,
                    (SELECT COUNT(*) FROM job_attempts ja WHERE ja.processing_job_id=j.processing_job_id) AS attempt_audit_count,
                    (SELECT COUNT(*) FROM job_events je WHERE je.processing_job_id=j.processing_job_id) AS event_count
             FROM processing_jobs j
             INNER JOIN job_types jt ON jt.job_type_id=j.job_type_id
             INNER JOIN job_statuses js ON js.job_status_id=j.job_status_id
             INNER JOIN projects p ON p.project_id=j.project_id
             INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id AND wm.user_id=?
             INNER JOIN roles r ON r.role_id=wm.role_id
             WHERE j.processing_job_id=? AND p.archived_at IS NULL'
        );
        $statement->execute([$userId,$jobId]);
        $job=$statement->fetch();
        if (!$job) return null;
        foreach (['processing_job_id','project_id','video_id','guideline_version_id','requested_by_user_id','attempts','max_attempts','timeout_seconds','cancel_requested_by_user_id','lock_version','attempt_audit_count','event_count'] as $key) {
            $job[$key]=$job[$key] !== null ? (int)$job[$key] : null;
        }
        $job['progress_percent']=(float)$job['progress_percent'];
        $job['checkpoint_data']=$job['checkpoint_data'] ? json_decode((string)$job['checkpoint_data'],true,32,JSON_THROW_ON_ERROR) : null;
        $canManage=in_array((string)$job['role_key'],self::MANAGE_ROLES,true);
        $status=(string)$job['status_key'];
        $job['lease_health']=$status !== 'running' ? null : (($job['lease_expires_at'] && strtotime((string)$job['lease_expires_at'].' UTC') > time()) ? 'active' : 'expired');
        $job['available_actions']=[
            'cancel'=>$canManage && in_array($status,['queued','running'],true) && !$job['cancel_requested_at'],
            'retry'=>$canManage && in_array($status,['failed','needs_review'],true) && $job['attempts'] < $job['max_attempts'],
        ];
        unset($job['role_id']);
        return $job;
    }

    public static function requestCancellation(PDO $pdo, int $jobId, int $userId, string $reason='User requested cancellation'): array
    {
        $pdo->beginTransaction();
        try {
            $job=self::lockedAuthorizedJob($pdo,$jobId,$userId,true);
            $status=(string)$job['status_key'];
            if ($status === 'cancelled') { $pdo->commit(); return self::snapshot($pdo,$jobId,$userId) ?? []; }
            if (in_array($status,self::TERMINAL,true)) throw new DomainException('terminal_job');
            $reason=mb_substr(trim($reason),0,500) ?: 'User requested cancellation';
            if ($status === 'queued') {
                $sql="UPDATE processing_jobs j JOIN job_statuses s ON s.status_key='cancelled' SET j.job_status_id=s.job_status_id,j.stage_key='cancelled',j.cancel_requested_at=UTC_TIMESTAMP(3),j.cancel_requested_by_user_id=?,j.cancel_reason=?,j.cancelled_at=UTC_TIMESTAMP(3),j.completed_at=UTC_TIMESTAMP(3),j.next_attempt_at=NULL,j.lock_version=j.lock_version+1 WHERE j.processing_job_id=?";
                $pdo->prepare($sql)->execute([$userId,$reason,$jobId]);
                self::syncTerminalChildren($pdo,$jobId,'cancelled');
                self::event($pdo,$jobId,'cancelled',$status,'cancelled',(string)$job['stage_key'],'cancelled',(float)$job['progress_percent'],'user',(string)$userId,['reason'=>$reason]);
            } else {
                $pdo->prepare('UPDATE processing_jobs SET cancel_requested_at=COALESCE(cancel_requested_at,UTC_TIMESTAMP(3)),cancel_requested_by_user_id=COALESCE(cancel_requested_by_user_id,?),cancel_reason=COALESCE(cancel_reason,?),lock_version=lock_version+1 WHERE processing_job_id=?')->execute([$userId,$reason,$jobId]);
                self::event($pdo,$jobId,'cancellation_requested',$status,$status,(string)$job['stage_key'],(string)$job['stage_key'],(float)$job['progress_percent'],'user',(string)$userId,['reason'=>$reason]);
            }
            $pdo->commit();
            return self::snapshot($pdo,$jobId,$userId) ?? [];
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $exception;
        }
    }

    public static function retry(PDO $pdo, int $jobId, int $userId): array
    {
        $pdo->beginTransaction();
        try {
            $job=self::lockedAuthorizedJob($pdo,$jobId,$userId,true);
            $status=(string)$job['status_key'];
            if ($status === 'queued') { $pdo->commit(); return self::snapshot($pdo,$jobId,$userId) ?? []; }
            if (!in_array($status,['failed','needs_review'],true)) throw new DomainException('job_not_retryable');
            if ((int)$job['attempts'] >= (int)$job['max_attempts']) throw new DomainException('attempt_limit_reached');
            $pdo->prepare("UPDATE processing_jobs j JOIN job_statuses s ON s.status_key='queued' SET j.job_status_id=s.job_status_id,j.stage_key='queued',j.next_attempt_at=UTC_TIMESTAMP(3),j.error_code=NULL,j.error_message=NULL,j.completed_at=NULL,j.lease_token=NULL,j.lease_expires_at=NULL,j.worker_id=NULL,j.cancel_requested_at=NULL,j.cancel_requested_by_user_id=NULL,j.cancel_reason=NULL,j.lock_version=j.lock_version+1 WHERE j.processing_job_id=?")->execute([$jobId]);
            self::event($pdo,$jobId,'manual_retry',$status,'queued',(string)$job['stage_key'],'queued',(float)$job['progress_percent'],'user',(string)$userId,['checkpoint_preserved'=>true]);
            $pdo->commit();
            return self::snapshot($pdo,$jobId,$userId) ?? [];
        } catch (Throwable $exception) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            throw $exception;
        }
    }

    private static function lockedAuthorizedJob(PDO $pdo, int $jobId, int $userId, bool $manage): array
    {
        $statement=$pdo->prepare('SELECT j.processing_job_id,j.stage_key,j.progress_percent,j.attempts,j.max_attempts,js.status_key,r.role_key FROM processing_jobs j INNER JOIN job_statuses js ON js.job_status_id=j.job_status_id INNER JOIN projects p ON p.project_id=j.project_id INNER JOIN workspace_members wm ON wm.workspace_id=p.workspace_id AND wm.user_id=? INNER JOIN roles r ON r.role_id=wm.role_id WHERE j.processing_job_id=? AND p.archived_at IS NULL FOR UPDATE');
        $statement->execute([$userId,$jobId]); $job=$statement->fetch();
        if (!$job) throw new OutOfBoundsException('not_found');
        if ($manage && !in_array((string)$job['role_key'],self::MANAGE_ROLES,true)) throw new UnexpectedValueException('forbidden');
        return $job;
    }

    private static function event(PDO $pdo,int $jobId,string $eventType,?string $fromStatus,?string $toStatus,?string $fromStage,?string $toStage,?float $progress,string $actorType,string $actorId,array $data=[]):void
    {
        $number=(int)$pdo->query('SELECT COALESCE(MAX(event_no),0)+1 FROM job_events WHERE processing_job_id='.(int)$jobId.' FOR UPDATE')->fetchColumn();
        $statement=$pdo->prepare('INSERT INTO job_events(processing_job_id,event_no,event_type,from_status,to_status,from_stage,to_stage,progress_percent,actor_type,actor_id,event_data) VALUES(?,?,?,?,?,?,?,?,?,?,?)');
        $statement->execute([$jobId,$number,$eventType,$fromStatus,$toStatus,$fromStage,$toStage,$progress,$actorType,$actorId,json_encode($data,JSON_THROW_ON_ERROR)]);
    }

    private static function syncTerminalChildren(PDO $pdo,int $jobId,string $status):void
    {
        $pdo->prepare('UPDATE generation_runs SET status=?,completed_at=UTC_TIMESTAMP(3) WHERE processing_job_id=?')->execute([$status,$jobId]);
        $pdo->prepare('UPDATE render_jobs SET status=?,completed_at=UTC_TIMESTAMP(3) WHERE processing_job_id=?')->execute([$status,$jobId]);
        $pdo->prepare('UPDATE campaign_rule_extraction_batches SET status=?,completed_at=UTC_TIMESTAMP(3) WHERE processing_job_id=?')->execute([$status,$jobId]);
        if ($status === 'cancelled') {
            $pdo->prepare("UPDATE guideline_versions gv JOIN processing_jobs j ON j.guideline_version_id=gv.guideline_version_id AND j.project_id=gv.project_id SET gv.status='failed',gv.error_code='cancelled',gv.error_message='Document processing was cancelled.',gv.processing_completed_at=UTC_TIMESTAMP(3) WHERE j.processing_job_id=? AND gv.status IN ('queued','processing')")->execute([$jobId]);
        }
    }
}
