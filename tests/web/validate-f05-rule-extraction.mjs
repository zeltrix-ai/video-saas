import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import fs from 'node:fs';

const read = path => fs.readFileSync(path, 'utf8');
const app = read('web/public/assets/app.js');
const html = read('web/public/index.html');
const api = read('web/public/api/campaign-rules.php');
const service = read('web/src/CampaignRuleService.php');
const worker = read('worker/takeclipps_worker.py');
const validator = read('src/clip_saas/campaign_rules.py');
const schema = read('database/schema.sql');
const migration = read('database/migrations/20260824_phase13_campaign_rule_extraction.sql');
const manifestBytes = fs.readFileSync('evals/manifests/f05-rule-extraction-v1.json');
const manifest = JSON.parse(manifestBytes);
const lock = read('evals/manifests/f05-rule-extraction-v1.sha256').trim().split(/\s+/)[0].toLowerCase();
const candidateBytes = fs.readFileSync('evals/manifests/f05-rule-extraction-v2.json');
const candidate = JSON.parse(candidateBytes);
const candidateLock = read('evals/manifests/f05-rule-extraction-v2.sha256').trim().split(/\s+/)[0].toLowerCase();

const checks = [
  ['frozen manifest checksum', crypto.createHash('sha256').update(manifestBytes).digest('hex') === lock],
  ['frozen candidate manifest checksum', crypto.createHash('sha256').update(candidateBytes).digest('hex') === candidateLock],
  ['one-variable policy comparison', candidate.comparison_parent === 'evals/manifests/f05-rule-extraction-v1.json' && candidate.changed_variable === 'deterministic_validation_policy_only' && candidate.policy_version === 'campaign-rule-policy.v2'],
  ['six deterministic document cases', manifest.cases.length === 6],
  ['pinned Qwen digest', service.includes(manifest.model.digest) && worker.includes('actual_digest != model_revision')],
  ['strict model schema', validator.includes('"additionalProperties": False') && validator.includes('TRUSTED_ID_FIELDS')],
  ['untrusted delimiters', validator.includes('UNTRUSTED_GUIDELINE_DATA_BEGIN') && validator.includes('untrusted document data')],
  ['exact server context', service.includes("'campaign-rule-context.v1'") && worker.includes('campaign_rule_context')],
  ['immutable storage tables', migration.includes('campaign_rule_extraction_batches') && schema.includes('trg_campaign_rule_batch_frozen_context')],
  ['f58 job type', worker.includes("'campaign_rule_extract'") || worker.includes('"campaign_rule_extract"')],
  ['proposals are not confirmed rules', html.includes('Proposed rules') && html.includes('proposed rules do not control generated clips until you confirm them') && service.includes("$proposal['is_confirmed']=false") && service.includes("'confirmed_rule_count'=>0")],
  ['safe retry and cancel UI', app.includes('data-rule-job-action="cancel"') && app.includes('data-rule-job-action="retry"')],
  ['authorization route', api.includes('currentUserId()') && service.includes('GuidelineService::projectAccess')],
  ['no model executable dispatch', !validator.includes('subprocess.') && !validator.includes('os.system') && !validator.includes('cursor.execute')],
];

for (const [name, pass] of checks) {
  assert.equal(pass, true, name);
  console.log(`PASS ${name}`);
}
console.log(`RESULT passed=${checks.length} failed=0`);
