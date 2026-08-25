import fs from 'node:fs';

const read = path => fs.readFileSync(new URL(`../../${path}`, import.meta.url), 'utf8');
const schema = read('database/schema.sql');
const worker = read('worker/takeclipps_worker.py');
const uploads = read('web/public/api/uploads.php');
const generations = read('web/public/api/generations.php');
const candidates = read('web/public/api/candidates.php');
const jobs = read('web/public/api/jobs.php');
const jobService = read('web/src/JobService.php');
const edits = read('web/public/api/edits.php');
const index = read('web/public/index.html');
const app = read('web/public/assets/app.js');

const checks = [];
const check = (condition, message) => checks.push({ condition: Boolean(condition), message });

check(schema.includes('CREATE TABLE project_videos'), 'schema defines immutable project video identities');
for (const table of ['processing_jobs', 'analysis_runs', 'generation_runs', 'edits', 'render_jobs']) {
  const block = schema.match(new RegExp(`CREATE TABLE ${table} \\(([\\s\\S]*?)\\n\\) ENGINE=InnoDB;`))?.[1] || '';
  check(block.includes('video_id BIGINT UNSIGNED'), `${table} carries video_id`);
}
check(schema.includes("requested_clip_count TINYINT UNSIGNED NOT NULL DEFAULT 3"), 'new videos default to up to three clips');
check(schema.includes('requested_candidate_count SMALLINT UNSIGNED NOT NULL DEFAULT 3'), 'generation snapshot defaults to three clips');
check(schema.includes('ck_generation_candidate_count'), 'database enforces the five-clip ceiling');
check(uploads.includes('project_videos') && uploads.includes("'video_id'"), 'upload API creates and returns a video identity');
check(generations.includes('VideoContext::resolve') && generations.includes('video_id'), 'generation API resolves exact video context');
check(generations.includes('request_id'), 'generation jobs support an idempotent request identity');
check(candidates.includes('gr.video_id') && candidates.includes('video_id'), 'candidate queries are video scoped');
check(jobs.includes('JobService::snapshot') && jobService.includes('j.video_id') && jobService.includes('attempts'), 'job progress exposes video scope and attempts');
check(edits.includes("ar.video_id") && edits.includes("candidate['video_id']"), 'edits and transcript lookup preserve candidate video scope');
check(worker.includes('def source_for_job(connection, project_id: int, video_id: int)'), 'worker source loader requires exact video_id');
check(!worker.includes("ORDER BY pa.sort_order LIMIT 1"), 'worker no longer selects the first project source');
check(worker.includes('a.video_id=%s'), 'worker transcript reuse is video scoped');
check(worker.includes("min(5, int(config.get(\"candidate_count\", 3)))"), 'worker caps requested candidates at five with default three');
check(index.includes('id="project-video-list"'), 'project manager exposes video selection');
check(index.includes('id="clip-count"') && index.includes('id="clip-count-warning"'), 'create workflow exposes per-video clip count and warning');
check(app.includes('currentVideoId') && app.includes('loadProjectVideos'), 'UI holds and loads exact video selection');
check(app.includes('video_id: currentVideoId'), 'generation request sends selected video_id');
check(app.includes('Video ${job.video_id}') && app.includes("processing-message"), 'processing UI keeps the exact job video visible');
check(app.includes('updateManagedClipWarning') && app.includes('data-video-count'), 'existing-video count changes show the quality warning immediately');
check(app.includes('resetVideoUploadForm') && app.includes("clipCount.value = '3'"), 'each new video workflow resets to the documented three-clip default');

let failures = 0;
for (const item of checks) {
  if (item.condition) console.log(`PASS ${item.message}`);
  else { failures += 1; console.error(`FAIL ${item.message}`); }
}
console.log(`${checks.length - failures}/${checks.length} video-context checks passed`);
if (failures) process.exitCode = 1;
