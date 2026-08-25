import fs from 'node:fs';

const read = path => fs.existsSync(path) ? fs.readFileSync(path, 'utf8') : '';
const files = {
  schema: read('database/schema.sql'), migration: read('database/migrations/20260824_phase11_monitoring_rollback.sql'),
  service: read('web/src/ReleaseService.php'), api: read('web/public/api/monitoring.php'),
  generation: read('web/src/GenerationService.php'), edits: read('web/src/EditHistoryService.php'),
  html: read('web/public/index.html'), js: read('web/public/assets/app.js'), css: read('web/public/assets/app.css'), worker: read('worker/takeclipps_worker.py'),
  spec: read('docs/product/features/F48-monitoring-versioning-rollback.md')
};
const checks = [
  ['phase11 migration exists', files.migration.length > 100],
  ['version registry table', /CREATE TABLE (IF NOT EXISTS )?release_component_versions/i.test(files.migration)],
  ['authoritative pointer table', /workspace_release_pointers/i.test(files.migration)],
  ['immutable snapshot table', /release_snapshots/i.test(files.migration)],
  ['structured telemetry table', /telemetry_events/i.test(files.migration)],
  ['alert and audit tables', /monitoring_alerts/i.test(files.migration) && /release_audit_events/i.test(files.migration)],
  ['release service exists', /final class ReleaseService/.test(files.service)],
  ['sensitive telemetry denied', /sensitive_dimension/.test(files.service)],
  ['optimistic concurrency', /stale_release_pointer/.test(files.service)],
  ['rollback target enforced', /missing_rollback_target/.test(files.service)],
  ['generation snapshots release', /snapshotForNewWork/.test(files.generation)],
  ['edits preserve release snapshot', /release_snapshot_id/.test(files.edits)],
  ['worker telemetry uses PyMySQL placeholders', /telemetry_events[\s\S]{0,700}VALUES\('telemetry-event\.v1',%s,%s/.test(files.worker) && !/telemetry_events[\s\S]{0,700}VALUES\('telemetry-event\.v1',\?/.test(files.worker)],
  ['monitoring API', /ReleaseService/.test(files.api) && /rollback/.test(files.api)],
  ['monitoring UI', /data-view="monitoring"/.test(files.html) && /monitoring-dashboard/.test(files.js)],
  ['direct monitoring route loads after session', /location\.hash\.slice\(1\) === 'monitoring'[\s\S]{0,100}await loadMonitoring\(\)/.test(files.js)],
  ['spec remains F41 F45 F58 dependent', /F41/.test(files.spec) && /F45/.test(files.spec) && /F58/.test(files.spec)],
  ['no autonomous AI rollback', /cannot promote versions, change release pointers, erase evidence, or execute pause, recovery, or rollback/.test(files.spec)]
];
let passed = 0;
for (const [name, ok] of checks) { console.log(`${ok ? 'PASS' : 'FAIL'} ${name}`); if (ok) passed++; }
console.log(`\n${passed}/${checks.length} checks passed`);
if (passed !== checks.length) process.exit(1);
