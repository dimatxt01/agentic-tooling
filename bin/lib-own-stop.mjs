import { existsSync, readFileSync, statSync } from 'node:fs';
import { resolve, isAbsolute } from 'node:path';
import { pathToFileURL } from 'node:url';

const OURS = 'agentic-on-stop.sh';
const RUNS_CHECK = /(?:^|[^\w.-])scripts\/check\.sh(?![\w.-])/;

const withoutComments = (text) => text.split('\n').filter((l) => !/^\s*#/.test(l)).join('\n');

function scriptFiles(command, repo) {
  const expanded = command.replace(/\$\{?CLAUDE_PROJECT_DIR\}?/g, repo).replace(/["']/g, '');
  return expanded.split(/\s+/).filter(Boolean)
    .map((t) => (isAbsolute(t) ? t : resolve(repo, t)))
    .filter((p) => existsSync(p) && statSync(p).isFile());
}

export function ownStopRunningCheck(repo, settings) {
  for (const entry of settings?.hooks?.Stop ?? []) {
    for (const hook of entry.hooks ?? []) {
      const command = hook.command ?? '';
      if (!command || command.includes(OURS)) continue;
      if (RUNS_CHECK.test(command)) return command;
      for (const file of scriptFiles(command, repo)) {
        if (RUNS_CHECK.test(withoutComments(readFileSync(file, 'utf8')))) return command;
      }
    }
  }
  return null;
}

export function hasOwnStopRunningCheck(repo) {
  const file = resolve(repo, '.claude/settings.json');
  if (!existsSync(file)) return null;
  return ownStopRunningCheck(repo, JSON.parse(readFileSync(file, 'utf8')));
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const found = hasOwnStopRunningCheck(resolve(process.argv[2]));
  if (found) { console.log(found); process.exit(0); }
  process.exit(1);
}
