import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..', '..');
const sql = fs.readFileSync(path.join(root, 'database', 'schema.sql'), 'utf8');
const html = fs.readFileSync(path.join(root, 'web', 'public', 'index.html'), 'utf8');
const css = fs.readFileSync(path.join(root, 'web', 'public', 'assets', 'app.css'), 'utf8');
const manifest = JSON.parse(fs.readFileSync(path.join(root, 'web', 'public', 'manifest.webmanifest'), 'utf8'));
const serviceWorker = fs.readFileSync(path.join(root, 'web', 'public', 'service-worker.js'), 'utf8');

const failures = [];
const pass = message => console.log(`PASS ${message}`);
const check = (condition, message) => condition ? pass(message) : failures.push(message);

const tableNames = new Set([...sql.matchAll(/CREATE TABLE\s+([a-z_]+)/gi)].map(match => match[1].toLowerCase()));
const foreignTargets = [...sql.matchAll(/REFERENCES\s+([a-z_]+)/gi)].map(match => match[1].toLowerCase());
const missingTargets = [...new Set(foreignTargets.filter(name => !tableNames.has(name)))];

check(tableNames.size >= 65, `schema defines ${tableNames.size} normalized tables (expected at least 65)`);
check(missingTargets.length === 0, `all ${foreignTargets.length} foreign keys target defined tables${missingTargets.length ? `; missing ${missingTargets.join(', ')}` : ''}`);
check(sql.includes('CREATE TABLE training_consents') && sql.includes('CREATE TABLE data_provenance') && sql.includes('CREATE TABLE model_promotions'), 'training consent, provenance, and promotion gates exist');
check(sql.includes('CREATE TABLE beat_sync_plans') && sql.includes('protect_speech') && sql.includes('protect_caption_readability'), 'beat-sync constraints protect speech and captions');

check(/<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">/.test(html), 'mobile viewport and safe-area mode are configured');
check(html.includes('class="bottom-nav"') && html.includes('class="side-nav"'), 'adaptive mobile and desktop navigation exist');
check(['home','create','projects','results','editor','learn','settings'].every(view => html.includes(`data-view="${view}"`)), 'all primary customer workflow views exist');
check(/min-height:\s*44px/.test(css) || /height:\s*44px/.test(css), '44px touch-target rule exists');
check(css.includes('env(safe-area-inset-bottom'), 'bottom controls account for device safe areas');
check(css.includes('@media (prefers-reduced-motion: reduce)'), 'reduced-motion preference is supported');

check(manifest.display === 'standalone' && manifest.start_url, 'PWA manifest defines standalone launch behavior');
check(Array.isArray(manifest.icons) && manifest.icons.length > 0, 'PWA manifest includes an icon');
check(manifest.icons.some(icon => icon.sizes === '192x192') && manifest.icons.some(icon => icon.sizes === '512x512'), 'PWA manifest includes 192px and 512px install icons');
check(manifest.icons.every(icon => fs.existsSync(path.join(root, 'web', 'public', icon.src))), 'every PWA icon file exists');
check(!serviceWorker.includes("caches.open(CACHE).then(cache => cache.add('/api/"), 'service worker does not pre-cache API data');
check(serviceWorker.includes("requestUrl.pathname.includes('/api/')"), 'service worker bypasses API requests');
check(serviceWorker.includes('fetch(event.request).then(response =>'), 'online asset requests prefer fresh network content');

if (failures.length) {
  for (const failure of failures) console.error(`FAIL ${failure}`);
  console.error(`\n${failures.length} check(s) failed.`);
  process.exit(1);
}

console.log(`\nAll foundation checks passed.`);
