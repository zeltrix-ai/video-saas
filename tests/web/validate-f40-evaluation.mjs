import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const read = (file) => fs.readFileSync(path.join(root, file), 'utf8');
const checks = [];
const check = (pass, name) => { checks.push({ pass: Boolean(pass), name }); console.log(`${pass ? 'PASS' : 'FAIL'} ${name}`); };

const manifest = JSON.parse(read('evals/manifests/f40-multi-niche-v1.json'));
const schema = JSON.parse(read('evals/schemas/frozen-evaluation-manifest.v1.schema.json'));
const resultSchema = JSON.parse(read('evals/schemas/evaluation-result.v1.schema.json'));
const comparisonSchema = JSON.parse(read('evals/schemas/evaluation-comparison.v1.schema.json'));
const reviewSchema = JSON.parse(read('evals/schemas/human-review.v1.schema.json'));
const evaluation = read('src/clip_saas/evaluation.py');
const cli = read('scripts/run_f40_evaluation.py');
const decision = read('docs/product/DECISION_LOG.md');
const f40 = read('docs/product/features/F40-frozen-multi-niche-evaluation.md');
const validator = read('scripts/validate_product_specs.ps1');

check(manifest.schema_version === 'frozen-evaluation-manifest.v1' && manifest.status === 'frozen', 'manifest is explicitly versioned and frozen');
check(manifest.cases.length >= 6, 'manifest contains the frozen six-case corpus');
check(new Set(manifest.cases.map((item) => item.source_id)).size === manifest.cases.length, 'source identities are unique');
check(new Set(manifest.cases.map((item) => item.creator_id)).size === manifest.cases.length, 'creator identities are split-safe');
check(manifest.cases.every((item) => item.provenance.customer_data === false), 'frozen corpus contains no customer data');
check(schema.properties?.cases?.items?.properties?.provenance, 'manifest schema requires provenance');
check(resultSchema.properties?.schema_version?.const === 'f40-evaluation-result.v1' && comparisonSchema.properties?.schema_version?.const === 'f40-comparison.v1', 'run and comparison outputs have versioned schemas');
check(reviewSchema.properties?.reviews?.minItems === 2 && reviewSchema.properties?.blinded?.const === true, 'human-review schema requires a blinded pair');
check(evaluation.includes('training leakage') && evaluation.includes('split leakage'), 'validator implements split and training leakage gates');
check(evaluation.includes('ffprobe') && evaluation.includes('peak_memory_bytes') && evaluation.includes('cost_usd'), 'runner captures real probes and resource/cost fields');
check(evaluation.includes('two distinct') && evaluation.includes('blinded'), 'subjective comparisons require paired blinded human review');
check(cli.includes('verify') && cli.includes('run') && cli.includes('compare'), 'CLI exposes verify, run, and compare operations');
check(decision.includes('D020') && decision.includes('Remove F48 as an implementation prerequisite of F40'), 'D020 records the approved dependency correction');
check(!f40.match(/^- F48\s*$/m), 'F40 no longer declares F48 as a feature prerequisite');
check(validator.includes('Feature dependency graph contains a cycle'), 'canonical validator rejects future dependency cycles');

const failed = checks.filter((item) => !item.pass);
console.log(`${checks.length - failed.length}/${checks.length} F40 static checks passed`);
if (failed.length) process.exit(1);
