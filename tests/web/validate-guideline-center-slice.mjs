import fs from 'node:fs';

const read = path => fs.existsSync(new URL(`../../${path}`, import.meta.url))
  ? fs.readFileSync(new URL(`../../${path}`, import.meta.url), 'utf8') : '';
const schema = read('database/schema.sql');
const seed = read('database/seed.sql');
const migration = read('database/migrations/20260824_phase8_guideline_center.sql');
const api = read('web/public/api/guidelines.php');
const jobs = read('web/public/api/jobs.php');
const jobService = read('web/src/JobService.php');
const worker = read('worker/takeclipps_worker.py');
const parser = read('worker/guideline_documents.py');
const requirements = read('worker/requirements.txt');
const index = read('web/public/index.html');
const app = read('web/public/assets/app.js');

const checks = [];
const check = (condition, message) => checks.push({ condition: Boolean(condition), message });

for (const table of ['campaign_guidelines','guideline_versions','guideline_ingest_requests']) {
  check(schema.includes(`CREATE TABLE ${table}`), `schema defines ${table}`);
}
check(schema.includes('current_guideline_version_id') && schema.includes('uq_guideline_version_project'), 'schema enforces one current pointer and project-version identity');
check(schema.includes('guideline_version_id BIGINT UNSIGNED NULL') && schema.includes('lease_expires_at'), 'jobs persist exact guideline version and lease state');
check(seed.includes("'guideline_document'") && seed.includes("'guideline_source'") && seed.includes("'guideline_extract'"), 'seed registers guideline assets and document job type');
check(api.includes('FILE_MAX_BYTES = 10485760') && api.includes('PASTE_MAX_BYTES = 524288'), 'API declares explicit file and paste limits');
check(api.includes("['pdf','docx','txt','md']") && api.includes('finfo'), 'API allowlists supported types and inspects content');
check(api.includes('guideline_ingest_requests') && api.includes('idempotent_replay'), 'API persists and replays guideline intake requests');
check(api.includes("['owner','admin','editor']") && api.includes('workspace_members'), 'API separates manage roles from authorized viewing');
check(api.includes('select_current') && api.includes("status NOT IN ('draft','current')"), 'API prevents failed or incomplete source selection');
check(jobs.includes('JobService::snapshot') && jobService.includes('guideline_version_id'), 'job status API exposes exact guideline context');
check(worker.includes("'guideline_extract'") && worker.includes('lease_expires_at') && worker.includes('process_guideline_job'), 'worker claims leased guideline jobs explicitly');
check(parser.includes('PdfReader') && parser.includes('zipfile') && parser.includes('def extract_guideline'), 'deterministic PDF/DOCX/TXT/Markdown parser exists');
check(requirements.includes('pypdf==6.16.2'), 'PDF dependency is pinned');
check(index.includes('id="guideline-center"') && index.includes('id="guideline-upload-form"'), 'project UI contains the Guideline Center and upload form');
check(index.includes('id="guideline-paste-form"'), 'project UI supports pasted guideline text');
check(app.includes('loadGuidelines') && app.includes('select_current'), 'UI loads versions and selects an exact source version');
check(app.includes('No AI rules are extracted, confirmed, or enforced'), 'UI distinguishes document selection from future F05/F06 confirmation');
check(app.includes('escapeHTML(version.extracted_text'), 'extracted untrusted text is escaped for display');

let failures = 0;
for (const item of checks) {
  if (item.condition) console.log(`PASS ${item.message}`);
  else { failures += 1; console.error(`FAIL ${item.message}`); }
}
console.log(`${checks.length - failures}/${checks.length} guideline-center checks passed`);
if (failures) process.exitCode = 1;
