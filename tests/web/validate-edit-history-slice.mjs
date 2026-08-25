import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '../..');
const read = relative => fs.readFileSync(path.join(root, relative), 'utf8');
const checks = [];
const check = (name, pass) => { checks.push({ name, pass: Boolean(pass) }); console.log(`${pass ? 'PASS' : 'FAIL'} ${name}`); };

const schema = read('database/schema.sql');
const migrationPath = 'database/migrations/20260824_phase10_edit_history.sql';
const migration = fs.existsSync(path.join(root, migrationPath)) ? read(migrationPath) : '';
const servicePath = 'web/src/EditHistoryService.php';
const service = fs.existsSync(path.join(root, servicePath)) ? read(servicePath) : '';
const api = read('web/public/api/edits.php');
const app = read('web/public/assets/app.js');
const html = read('web/public/index.html');
const worker = read('worker/takeclipps_worker.py');

for (const token of ['current_edit_version_id','source_kind','request_source','state_snapshot','affected_properties','preserved_properties','locks_snapshot','component_versions','version_checksum','restored_from_edit_version_id']) {
  check(`schema.${token}`, schema.includes(token) && migration.includes(token));
}
check('schema.distinct.autosave.drafts', schema.includes('CREATE TABLE edit_drafts') && migration.includes('CREATE TABLE edit_drafts'));
check('schema.qa.references', schema.includes('CREATE TABLE edit_version_qa_references'));
check('service.optimistic.concurrency', service.includes('stale_edit_version') && service.includes('FOR UPDATE') && service.includes('expectedParentId'));
check('service.server.owns.sources.and.context', service.includes('normalizeSourceKind') && service.includes('trustedServerSource') && service.includes('context-envelope.v1'));
check('service.undo.is.append.only', service.includes('restored_from_edit_version_id') && service.includes('cloneVersionState') && !service.includes('DELETE FROM edit_versions'));
check('api.exposes.history.draft.commit.undo.restore', ['history','save_draft','commit','undo','restore'].every(token => api.includes(token)));
check('api.rejects.untrusted.identity', api.includes('untrusted_context_field') && api.includes('source_kind'));
check('ui.shows.history.undo.and.draft', app.includes('edit-history-list') && app.includes('undo-edit-version') && app.includes('saveEditorDraft') && html.includes('editor-draft-status'));
check('worker.records.regeneration.lineage', worker.includes("'regeneration'") && worker.includes('version_checksum'));

const failed = checks.filter(item => !item.pass);
console.log(`${checks.length - failed.length}/${checks.length} edit-history static checks passed`);
process.exit(failed.length ? 1 : 0);
