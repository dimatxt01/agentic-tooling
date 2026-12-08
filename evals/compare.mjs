// Regression gate: compare the latest eval run with evals/baseline.json.
//   node evals/compare.mjs              -> exit 1 if any task got worse than baseline
//   node evals/compare.mjs --update     -> write the latest run as the new baseline (do this on main)
// "Worse" = was solved and now isn't, or passes fewer tests than baseline (minus EVAL_TOLERANCE, default 0).
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = new URL('./results/', import.meta.url).pathname;
const baselinePath = new URL('./baseline.json', import.meta.url).pathname;
const runs = readdirSync(dir).filter((f) => f.endsWith('.jsonl')).sort();
if (runs.length === 0) { console.error('no eval results; run evals/run.sh first'); process.exit(1); }
const latest = readFileSync(join(dir, runs.at(-1)), 'utf8').trim().split('\n').map((l) => JSON.parse(l));

if (process.argv.includes('--update')) {
  const baseline = Object.fromEntries(latest.map((r) => [r.task, { passed: r.passed, total: r.total, solved: r.solved, label: r.label }]));
  writeFileSync(baselinePath, JSON.stringify(baseline, null, 2) + '\n');
  console.log(`baseline updated from ${runs.at(-1)}`);
  process.exit(0);
}

if (!existsSync(baselinePath)) { console.log('no baseline yet: nothing to compare (run with --update on main)'); process.exit(0); }
const baseline = JSON.parse(readFileSync(baselinePath, 'utf8'));
const tolerance = Number(process.env.EVAL_TOLERANCE ?? 0);
const regressions = [];
for (const r of latest) {
  const b = baseline[r.task];
  if (!b) { console.log(`new task ${r.task}: ${r.passed}/${r.total}`); continue; }
  const worse = (b.solved && !r.solved) || r.passed < b.passed - tolerance;
  console.log(`${worse ? '✗' : '✓'} ${r.task}: ${b.passed}/${b.total} -> ${r.passed}/${r.total}${r.tamperedTests ? ' (edited tests!)' : ''}`);
  if (worse) regressions.push(r.task);
}
if (regressions.length) { console.error(`\nREGRESSION in: ${regressions.join(', ')}`); process.exit(1); }
console.log('\nno regressions');
