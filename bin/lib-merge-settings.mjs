// Merge agentic-tooling's guardrails into an existing .claude/settings.json without losing anything.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { ownStopRunningCheck } from './lib-own-stop.mjs';
const [target, template] = process.argv.slice(2);
const add = JSON.parse(readFileSync(template, 'utf8'));
const cur = existsSync(target) ? JSON.parse(readFileSync(target, 'utf8')) : {};
const changes = [];
const notes = [];
const repo = resolve(dirname(target), '..');
const ownStop = ownStopRunningCheck(repo, cur);

cur.permissions ??= {};
for (const kind of ['allow', 'ask', 'deny']) {
  const set = new Set(cur.permissions[kind] ?? []);
  for (const rule of add.permissions[kind] ?? []) if (!set.has(rule)) { set.add(rule); changes.push(`${kind} ${rule}`); }
  if (set.size) cur.permissions[kind] = [...set];
}

cur.hooks ??= {};
for (const [event, entries] of Object.entries(add.hooks ?? {})) {
  cur.hooks[event] ??= [];
  for (const entry of entries) {
    const script = entry.hooks[0].command.split('/').pop().replace(/"/g, '');
    if (event === 'Stop' && ownStop) {
      if (JSON.stringify(cur.hooks[event]).includes(script)) {
        notes.push(`  WARN  .claude/settings.json has a duplicate Stop hook: ${script} runs scripts/check.sh next to your own Stop hook (${ownStop}), so every check runs twice in parallel. Nothing was deleted; remove the ${script} Stop entry from .claude/settings.json and delete .claude/hooks/${script} yourself.`);
      } else {
        notes.push(`  skip  ${script} Stop entry: your Stop hook (${ownStop}) already runs scripts/check.sh`);
      }
      continue;
    }
    if (!JSON.stringify(cur.hooks[event]).includes(script)) {
      cur.hooks[event].push(entry);
      changes.push(`hook ${script}`);
    }
  }
}

writeFileSync(target, JSON.stringify(cur, null, 2) + '\n');
console.log(changes.length ? `  merge .claude/settings.json: ${changes.join(', ')}` : `  keep  .claude/settings.json (already has guardrails)`);
for (const n of notes) console.log(n);
