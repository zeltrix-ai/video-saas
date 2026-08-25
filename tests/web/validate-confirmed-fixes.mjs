import fs from 'node:fs';

const read = path => fs.readFileSync(new URL(`../../${path}`, import.meta.url), 'utf8');
const app = read('web/public/assets/app.js');
const index = read('web/public/index.html');
const candidates = read('web/public/api/candidates.php');
const edits = read('web/public/api/edits.php');
const schema = read('database/schema.sql');
const worker = read('worker/takeclipps_worker.py');

const checks = [];
const check = (condition, message) => checks.push({ condition: Boolean(condition), message });

check(candidates.includes('VideoContext::resolve') || candidates.includes('requireProjectAccess') || candidates.includes('authorizedProject'), 'candidate lookup explicitly authorizes the project and selected video');
check(app.includes("location.hash.slice(1) === 'auth'") && app.includes("navigate('home')"), 'authenticated auth route exits to Home');
check(index.includes('id="delete-account-dialog"') && index.includes('aria-labelledby="delete-account-title"'), 'accessible deletion dialog exists');
check(!app.includes('window.prompt('), 'native deletion prompt is removed');
check(app.includes('caption_overrides') && app.includes('editor-caption-cue'), 'editor exposes immutable caption corrections');
check(app.includes('source_text_policy') && app.includes('caption_placement'), 'editor sends source-text and placement policy');
check(edits.includes('caption_overrides') && edits.includes('source_text_policy') && edits.includes('caption_placement'), 'edit API validates caption correction and placement input');
check(schema.includes('source_text_detected') && schema.includes('source_text_policy') && schema.includes('placement'), 'caption schema stores collision policy and outcome');
check(schema.includes('confidence DECIMAL(6,5)'), 'caption cue confidence is stored');
check(worker.includes('detect_source_text_presence') && worker.includes('source_text_policy'), 'renderer detects source text before caption burn-in');
check(worker.includes('small.en') && worker.includes('ai_model_version_id'), 'ASR defaults to small.en and records model provenance');

let failures = 0;
for (const item of checks) {
  if (item.condition) console.log(`PASS ${item.message}`);
  else { failures += 1; console.error(`FAIL ${item.message}`); }
}
if (failures) process.exitCode = 1;
