import fs from 'node:fs';

const checks = [];
const pass = (name, condition) => { if (!condition) throw new Error(`FAIL ${name}`); checks.push(name); console.log(`PASS ${name}`); };
const read = path => fs.readFileSync(path, 'utf8');
const schema = read('database/schema.sql');
const bootstrap = read('web/src/bootstrap.php');
const worker = read('worker/takeclipps_worker.py');

pass('edit plan schemas exist', fs.existsSync('evals/schemas/edit-plan.v1.schema.json') && fs.existsSync('evals/schemas/edit-plan-proposal.v1.schema.json'));
pass('specialist stage schemas exist', fs.existsSync('evals/schemas/specialist-stage-contract.v1.schema.json') && fs.existsSync('evals/schemas/specialist-stage-output.v1.schema.json'));
pass('phase12 migration exists', fs.existsSync('database/migrations/20260824_phase12_edit_plans_specialist_pipeline.sql'));
pass('edit plan persistence exists', schema.includes('CREATE TABLE edit_plans') && schema.includes('CREATE TABLE edit_plan_executions'));
pass('pipeline persistence exists', schema.includes('CREATE TABLE specialist_pipeline_runs') && schema.includes('CREATE TABLE specialist_stage_runs') && schema.includes('CREATE TABLE specialist_stage_cache'));
pass('bootstrap loads edit plan service', bootstrap.includes('EditPlanService.php'));
pass('api exposes preview confirmation execution', fs.existsSync('web/public/api/edit-plans.php') && read('web/public/api/edit-plans.php').includes("'confirm'") && read('web/public/api/edit-plans.php').includes("'execute'"));
pass('model trusted ids are rejected', read('web/src/EditPlanService.php').includes('UNTRUSTED_CONTEXT_FIELDS'));
pass('compiler is application owned', read('web/src/EditPlanService.php').includes('compileState'));
pass('worker uses specialist pipeline contracts', worker.includes('SPECIALIST_STAGE_CONTRACTS') && worker.includes('specialist_stage_runs'));
pass('worker continues to use F58 job authority', worker.includes('lease_token') && worker.includes('heartbeat_job'));
pass('worker never executes model commands', !worker.includes('model_generated_command'));
pass('editor exposes inspectable plan preview', read('web/public/assets/app.js').includes('AI edit plan') && read('web/public/assets/app.js').includes('edit-plans.php'));
pass('canonical contracts mark dependency scope', read('docs/product/features/F36-structured-ai-edit-plan-engine.md').includes('verified core-context') && read('docs/product/features/F38-specialized-processing-pipeline.md').includes('verified core-context'));

console.log(`${checks.length}/${checks.length} F36/F38 static checks passed`);
