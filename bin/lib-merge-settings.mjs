// Merge agentic-tooling's guardrails into an existing .claude/settings.json without losing anything.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
const [target, template] = process.argv.slice(2);
const add = JSON.parse(readFileSync(template, 'utf8'));
const cur = existsSync(target) ? JSON.parse(readFileSync(target, 'utf8')) : {};
const changes = [];

cur.permissions ??= {};
for (const kind of ['allow', 'ask', 'deny']) {
  const set = new Set(cur.permissions[kind] ?? []);
  for (const rule of add.permissions[kind] ?? []) if (!set.has(rule)) { set.add(rule); changes.push(`${kind} ${rule}`); }
  if (set.size) cur.permissions[kind] = [...set];
}

cur.hooks ??= {};
cur.hooks.PreToolUse ??= [];
for (const entry of add.hooks.PreToolUse) {
  const script = entry.hooks[0].command.split('/').pop().replace(/"/g, '');
  if (!JSON.stringify(cur.hooks.PreToolUse).includes(script)) {
    cur.hooks.PreToolUse.push(entry);
    changes.push(`hook ${script}`);
  }
}

writeFileSync(target, JSON.stringify(cur, null, 2) + '\n');
console.log(changes.length ? `  merge .claude/settings.json: ${changes.join(', ')}` : `  keep  .claude/settings.json (already has guardrails)`);
