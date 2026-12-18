// Merge templates into personal Claude Code settings. Prints a diff and writes only after a "y" answer.
// Usage: node lib-personal-settings.mjs <target settings.json> <template.json> [more templates...]
// Lists are unioned (autoMode lists always keep "$defaults" first), objects merge, template scalars win.
// AGENTIC_GITHUB_ORGS="acme,beta" replaces the <your-github-org> placeholder with one entry per org.
import { existsSync, mkdirSync, readFileSync, writeFileSync, copyFileSync, mkdtempSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { tmpdir } from 'node:os';
import { spawnSync } from 'node:child_process';
import { createInterface } from 'node:readline';

const [target, ...templates] = process.argv.slice(2);
const PLACEHOLDER = '<your-github-org>';
const orgs = (process.env.AGENTIC_GITHUB_ORGS ?? '').split(',').map((s) => s.trim()).filter(Boolean);

const merge = (cur, add) => {
  if (Array.isArray(add)) return [...new Set([...(Array.isArray(cur) ? cur : []), ...add])];
  if (add && typeof add === 'object') {
    const out = cur && typeof cur === 'object' && !Array.isArray(cur) ? { ...cur } : {};
    for (const [k, v] of Object.entries(add)) out[k] = merge(out[k], v);
    return out;
  }
  return add;
};

const before = existsSync(target) ? readFileSync(target, 'utf8') : '{}\n';
let next = JSON.parse(before);
// The org placeholder is only added while the user's environment list has nothing of their own.
const ownEnv = (next.autoMode?.environment ?? []).some((x) => x !== '$defaults');
for (const t of templates) next = merge(next, JSON.parse(readFileSync(t, 'utf8')));
for (const [k, list] of Object.entries(next.autoMode ?? {})) {
  if (!Array.isArray(list)) continue;
  let rest = list.filter((x) => x !== '$defaults');
  if (k === 'environment' && ownEnv && !orgs.length) rest = rest.filter((x) => !x.includes(PLACEHOLDER) || before.includes(PLACEHOLDER));
  if (orgs.length) rest = rest.flatMap((x) => (x.includes(PLACEHOLDER) ? orgs.map((o) => x.replace(PLACEHOLDER, o)) : [x]));
  next.autoMode[k] = ['$defaults', ...rest];
}
const after = JSON.stringify(next, null, 2) + '\n';

if (after === before) { console.log(`no changes: ${target} already has these settings`); process.exit(0); }
const dir = mkdtempSync(join(tmpdir(), 'agentic-'));
writeFileSync(join(dir, 'now.json'), before);
writeFileSync(join(dir, 'proposed.json'), after);
const d = spawnSync('diff', ['-u', join(dir, 'now.json'), join(dir, 'proposed.json')], { encoding: 'utf8' });
console.log(`Proposed change to ${target}:`);
process.stdout.write(d.stdout);
if (after.includes(PLACEHOLDER)) console.log(`\nnote: replace ${PLACEHOLDER} with your GitHub org, or rerun with AGENTIC_GITHUB_ORGS=org1,org2`);

const rl = createInterface({ input: process.stdin, terminal: false });
process.stdout.write(`\nWrite ${target}? [y/N] `);
let answered = false;
rl.on('line', (line) => {
  if (answered) return;
  answered = true;
  rl.close();
  if (line.trim().toLowerCase() !== 'y') { console.log('not written'); return; }
  mkdirSync(dirname(target), { recursive: true });
  if (existsSync(target)) copyFileSync(target, `${target}.bak.${Date.now()}`);
  writeFileSync(target, after);
  console.log('written (the old file is kept as a .bak next to it)');
});
rl.on('close', () => { if (!answered) console.log('\nno answer: not written'); });
