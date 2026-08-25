import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '../..');
const read = relative => fs.readFileSync(path.join(root, relative), 'utf8');
const checks = [];
const check = (name, pass) => { checks.push({ name, pass: Boolean(pass) }); console.log(`${pass ? 'PASS' : 'FAIL'} ${name}`); };

const decisions = read('docs/product/DECISION_LOG.md');
const roadmap = read('docs/product/IMPLEMENTATION_ROADMAP.md');
const catalog = read('docs/product/FEATURE_CATALOG.md');
const architecture = read('docs/product/SYSTEM_ARCHITECTURE.md');
const workflows = read('docs/product/USER_WORKFLOWS.md');
const qa = read('docs/product/QA_ACCEPTANCE_MATRIX.md');
const specs = Object.fromEntries(['F36','F37','F38','F45','F54','F55'].map(id => {
  const filename = fs.readdirSync(path.join(root, 'docs/product/features')).find(name => name.startsWith(`${id}-`));
  return [id, read(`docs/product/features/${filename}`)];
}));

check('D020 remains append-only before D021', decisions.indexOf('## D020') >= 0 && decisions.indexOf('## D020') < decisions.indexOf('## D021'));
check('D021 explicitly resolves the post-D020 cycle', decisions.includes('D021 resolves the dependency-cycle consequence encountered after D020'));
check('D021 preserves F37 partial status', decisions.includes('F37 remains Partial until the publication extension passes with F55') && /\| F37 \|[^\n]+\| partial \|/.test(catalog));
check('roadmap declares executable immediate order', roadmap.includes('verified F37 core + F41 + F58 →\nF45 → F48 → F36/F38 → F05'));
for (const id of ['F36','F38','F45','F54']) check(`${id} consumes verified non-publication core`, specs[id].includes('F37 (verified core-context capability'));
check('F55 owns deferred publication extension', specs.F55.includes('F55 completes its publication extension under D021') && specs.F55.includes('cancel or reschedule'));
check('F37 retains publication acceptance case', specs.F37.includes('Publication scheduling and mutation target the exact authorized destination'));
check('architecture and workflow distinguish both contexts', architecture.includes('Core and publication context boundary') && workflows.includes('The F55 publishing workflow must extend it'));
check('QA matrix requires exact publication identity', qa.includes('exact destination and approved artifact/version identity'));

const failed = checks.filter(item => !item.pass);
console.log(`${checks.length - failed.length}/${checks.length} D021 dependency checks passed`);
process.exit(failed.length ? 1 : 0);
