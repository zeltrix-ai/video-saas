import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '../..');
const read = relative => fs.readFileSync(path.join(root, relative), 'utf8');
const checks = [];
const check = (name, pass) => { checks.push({ name, pass }); console.log(`${pass ? 'PASS' : 'FAIL'} ${name}`); };

const schema = read('database/schema.sql');
const migration = read('database/migrations/20260824_phase9_reliable_jobs.sql');
const worker = read('worker/takeclipps_worker.py');
const jobsApi = read('web/public/api/jobs.php');
const service = read('web/src/JobService.php');
const app = read('web/public/assets/app.js');
const html = read('web/public/index.html');

for (const token of ['next_attempt_at', 'checkpoint_data', 'cancel_requested_at', 'worker_id', 'lock_version', 'dead_lettered_at']) {
  check(`schema.processing_jobs.${token}`, schema.includes(token) && migration.includes(token));
}
for (const table of ['job_stage_policies', 'job_attempts', 'job_events']) check(`schema.${table}`, schema.includes(`CREATE TABLE ${table}`));
for (const status of ['needs_review', 'dead_lettered']) check(`status.${status}`, schema.includes(`'${status}'`));
check('worker.claims.all.supported.jobs.with.lease', /type_key IN \('generate','render','guideline_extract','specialist_pipeline','campaign_rule_extract'\)/.test(worker) && worker.includes('lease_token'));
check('worker.guards.stage.writes.by.lease', worker.includes('def advance_job') && worker.includes("lease_token=%s") && worker.includes("lease_expires_at>UTC_TIMESTAMP(3)"));
check('worker.has.heartbeat.checkpoint.retry.cancel', ['heartbeat_job', 'checkpoint_data', 'handle_job_failure', 'acknowledge_cancellation'].every(token => worker.includes(token)));
check('api.supports.authorized.cancel.retry.reconnect', ['requestCancellation', 'retry', 'snapshot'].every(token => service.includes(token)) && jobsApi.includes('Auth::requireCsrf'));
check('ui.reconnect.cancel.retry', app.includes('job-cancel') && app.includes('job-retry') && html.includes('job-cancel'));
check('model.output.never.job.authority', worker.includes('JOB_POLICIES') && !service.includes('model_generated'));

const failed = checks.filter(item => !item.pass).length;
console.log(`${checks.length - failed}/${checks.length} reliable-job static checks passed`);
process.exit(failed ? 1 : 0);
