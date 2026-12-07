// Merge agent-setup's guardrails into an existing .claude/settings.json without losing anything.
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
const [target, template] = process.argv.slice(2);
const add = JSON.parse(readFileSync(template, 'utf8'));
const cur = existsSync(target) ? JSON.parse(readFileSync(target, 'utf8')) : {};
const changes = [];

cur.permissions ??= {};
const deny = new Set(cur.permissions.deny ?? []);
for (const rule of add.permissions.deny) if (!deny.has(rule)) { deny.add(rule); changes.push(`deny ${rule}`); }
cur.permissions.deny = [...deny];

cur.hooks ??= {};
cur.hooks.PreToolUse ??= [];
const guardCmd = add.hooks.PreToolUse[0].hooks[0].command;
const hasGuard = JSON.stringify(cur.hooks.PreToolUse).includes('guard.sh');
if (!hasGuard) { cur.hooks.PreToolUse.push(add.hooks.PreToolUse[0]); changes.push(`hook ${guardCmd}`); }

writeFileSync(target, JSON.stringify(cur, null, 2) + '\n');
console.log(changes.length ? `  merge ${target}: ${changes.join(', ')}` : `  keep ${target} (already has guardrails)`);
