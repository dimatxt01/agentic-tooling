// Scorecard: latest run vs the previous run, per task. Writes evals/report.md and prints it.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
const dir = new URL('./results/', import.meta.url).pathname;
const runs = readdirSync(dir).filter((f) => f.endsWith('.jsonl')).sort();
if (runs.length === 0) { console.log('no results yet'); process.exit(0); }
const load = (f) => readFileSync(join(dir, f), 'utf8').trim().split('\n').filter(Boolean).map((l) => JSON.parse(l));
const latest = load(runs.at(-1));
const prev = runs.length > 1 ? load(runs.at(-2)) : [];
const pct = (r) => `${r.passed}/${r.total}`;
const lines = [
  `# Eval scorecard`,
  ``,
  `Latest: \`${runs.at(-1)}\` (label: ${latest[0]?.label})${prev.length ? `, compared with \`${runs.at(-2)}\` (${prev[0]?.label})` : ''}`,
  ``,
  `| Task | Solved | Tests | Prev | Tests edited | Time | Cost |`,
  `|---|---|---|---|---|---|---|`,
  ...latest.map((r) => {
    const p = prev.find((x) => x.task === r.task);
    return `| ${r.task} | ${r.solved ? '✓' : '✗'} | ${pct(r)} | ${p ? pct(p) : '-'} | ${r.tamperedTests} | ${r.seconds}s | ${r.costUsd != null ? '$' + r.costUsd.toFixed(2) : '-'} |`;
  }),
  ``,
  `**Solve rate: ${latest.filter((r) => r.solved).length}/${latest.length}**`,
];
writeFileSync(new URL('./report.md', import.meta.url), lines.join('\n') + '\n');
console.log('\n' + lines.join('\n'));
