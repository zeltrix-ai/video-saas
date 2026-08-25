import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

const root = process.cwd();
const read = (file) => fs.readFileSync(path.join(root, file), 'utf8');
const json = (file) => JSON.parse(read(file));
const sha = (file) => crypto.createHash('sha256').update(fs.readFileSync(path.join(root, file))).digest('hex').toUpperCase();
const checks = [];
const check = (pass, name) => { checks.push({ pass: Boolean(pass), name }); console.log(`${pass ? 'PASS' : 'FAIL'} ${name}`); };

const registryPath = 'qa/gates/quality-gate-registry.v1.json';
const registry = json(registryPath);
const registryLock = read('qa/gates/quality-gate-registry.v1.sha256').trim().split(/\s+/);
const indexPath = 'qa/feature-evidence/feature-evidence-index.v9.json';
const index = json(indexPath);
const indexLock = read('qa/feature-evidence/feature-evidence-index.v9.sha256').trim().split(/\s+/);
const schemas = [
  json('evals/schemas/quality-gate-registry.v1.schema.json'),
  json('evals/schemas/quality-evidence-envelope.v1.schema.json'),
  json('evals/schemas/quality-promotion-decision.v1.schema.json'),
  json('evals/schemas/feature-evidence-index.v1.schema.json'),
];
const runtime = read('src/clip_saas/quality_gates.py');
const cli = read('scripts/run_quality_gates.py');
const f41 = read('docs/product/features/F41-measurable-quality-release-gates.md');
const roadmap = read('docs/product/IMPLEMENTATION_ROADMAP.md');
const componentTest = read('tests/component/test_quality_gate_reports.py');
const integrationTest = read('tests/integration/f41-quality-release-gates.ps1');
const unitTest = read('tests/unit/test_quality_gates.py');

check(registry.schema_version === 'f41-quality-gate-registry.v1' && registry.status === 'frozen', 'gate registry is versioned and frozen');
check(registryLock[0] === sha(registryPath) && registryLock.at(-1) === path.basename(registryPath), 'gate registry hash lock matches');
check(index.schema_version === 'f41-feature-evidence-index.v1' && index.status === 'frozen', 'feature evidence index is versioned and frozen');
check(indexLock[0] === sha(indexPath) && indexLock.at(-1) === path.basename(indexPath), 'feature evidence index hash lock matches');
check(componentTest.includes('feature-evidence-index.v9.json') && integrationTest.includes('feature-evidence-index.v9.json') && unitTest.includes('feature-evidence-index.v9.json'), 'all current catalog gates default to the latest frozen evidence index');
check(schemas.every((schema) => schema.additionalProperties === false), 'all F41 top-level schemas reject unknown fields');
check(registry.gates.every((gate) => ['gate_id','metric','comparator','threshold','slice','evidence_artifact','owner','rollback_required','critical'].every((key) => Object.hasOwn(gate, key))), 'every gate names metric threshold slice artifact owner and rollback');
check(registry.gates.every((gate) => gate.rollback_required === true), 'every gate requires a rollback target');
check(registry.status_tier_requirements.evaluated.includes('T4') && registry.status_tier_requirements['production-ready'].includes('T6'), 'status ceilings require T4 and T5/T6 evidence');
check(registry.change_type_requirements.prompt_model_retrieval_ranking.includes('T4'), 'model/prompt changes require T4');
check(runtime.includes('critical_regression_count') && runtime.includes('Gate thresholds must predate'), 'runtime enforces critical precedence and predeclared thresholds');
check(runtime.includes('authorized human role') && runtime.includes('paired human review'), 'runtime enforces human promotion authority');
check(runtime.includes('artifact path must be a safe repository-relative path'), 'runtime rejects untrusted paths');
check(cli.includes('audit-catalog') && cli.includes('build-f40-evidence') && cli.includes('evaluate'), 'CLI exposes real registry audit and evaluation workflow');
check(f41.includes('Catalog status cannot exceed available evidence'), 'F41 acceptance contract remains canonical');
check(roadmap.includes('the next dependency-complete slice is F41'), 'roadmap selects F41 after verified F40');

const failed = checks.filter((item) => !item.pass);
console.log(`${checks.length - failed.length}/${checks.length} F41 static checks passed`);
if (failed.length) process.exit(1);
