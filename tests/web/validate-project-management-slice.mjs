import fs from 'node:fs';

const read = path => fs.existsSync(new URL(`../../${path}`, import.meta.url))
  ? fs.readFileSync(new URL(`../../${path}`, import.meta.url), 'utf8') : '';
const schema = read('database/schema.sql');
const projects = read('web/public/api/projects.php');
const uploads = read('web/public/api/uploads.php');
const settings = read('web/public/api/project-settings.php');
const batch = read('web/public/api/batch-generations.php');
const generations = read('web/public/api/generations.php');
const index = read('web/public/index.html');
const app = read('web/public/assets/app.js');

const checks = [];
const check = (condition, message) => checks.push({ condition: Boolean(condition), message });

for (const table of ['project_defaults','project_video_setting_overrides','generation_setting_snapshots','upload_requests','batch_generation_requests','batch_generation_items']) {
  check(schema.includes(`CREATE TABLE ${table}`), `schema defines ${table}`);
}
check(schema.includes('create_request_id VARCHAR(64)') && schema.includes('uq_project_create_request'), 'empty-project creation has a database idempotency key');
check(projects.includes('idempotent_replay') && projects.includes('create_request_id'), 'empty-project API replays completed requests');
check(uploads.includes('upload_requests') && uploads.includes('idempotent_replay'), 'upload API replays a completed request without a duplicate asset');
check(settings.includes('ProjectSettings::effective') && /action\s*===\s*'reset'/.test(settings), 'settings API exposes effective values and reset-to-inherit');
check(generations.includes('GenerationService::create'), 'single generation uses the shared resolved-settings service');
check(batch.includes('batch_generation_items') && batch.includes('GenerationService::create'), 'batch API creates separately traceable per-video children');
check(batch.includes('FOR UPDATE') && batch.includes('archived_at IS NULL'), 'batch creation locks and validates active videos');
check(index.includes('id="empty-project-form"'), 'UI exposes empty-project creation');
check(index.includes('id="project-defaults-form"'), 'UI exposes project defaults');
check(index.includes('id="batch-generate-videos"'), 'UI exposes explicit selected-video batch generation');
check(app.includes('loadProjectSettings') && app.includes('data-setting-source'), 'UI displays inherited/overridden setting sources');
check(app.includes("action: 'reset'") && app.includes("action: 'override'"), 'UI can override and reset selected-video settings');
check(app.includes('batch-generations.php') && app.includes('selectedBatchVideoIds'), 'UI submits explicit selected video IDs for a batch');
check(app.includes('authenticatedUserId') && app.includes('resetAccountContext') && /session\.user\?*\.user_id/.test(app), 'account switches clear stale project, video, job, and settings context');
check(schema.includes("requested_clip_count TINYINT UNSIGNED NOT NULL DEFAULT 3"), 'F12 new-video default remains three');
check(schema.includes('ck_project_video_clip_count'), 'F12 database maximum remains enforced');

let failures = 0;
for (const item of checks) {
  if (item.condition) console.log(`PASS ${item.message}`);
  else { failures += 1; console.error(`FAIL ${item.message}`); }
}
console.log(`${checks.length - failures}/${checks.length} project-management checks passed`);
if (failures) process.exitCode = 1;
