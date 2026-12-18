// Write scripts/check.sh for a repo: templates/check.sh with the "# @STACK@" line replaced by commands for
// every stack found at the repo root. Usage: node lib-check-sh.mjs <repo> <template>  (prints the script)
// Stacks: node (npm/pnpm/yarn/bun), Expo/React Native, iOS (SwiftPM, Xcode), Android (Gradle), Python, Go, Rust.
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const [repo, template] = process.argv.slice(2);
const has = (f) => existsSync(join(repo, f));
const read = (f) => (has(f) ? readFileSync(join(repo, f), 'utf8') : '');
const ls = (d) => (has(d) ? readdirSync(join(repo, d)) : []);
const out = [];
const add = (...lines) => out.push(...lines, '');

// Node, and Expo / React Native on top of it
let mobileJs = false;
if (has('package.json')) {
  const pkg = JSON.parse(read('package.json'));
  const scripts = pkg.scripts ?? {};
  const deps = { ...pkg.dependencies, ...pkg.devDependencies };
  mobileJs = 'expo' in deps || 'react-native' in deps;
  const pm = has('pnpm-lock.yaml') ? 'pnpm' : has('yarn.lock') ? 'yarn' : has('bun.lockb') || has('bun.lock') ? 'bun' : 'npm';
  const install = {
    npm: has('package-lock.json') ? 'npm ci' : 'npm install',
    pnpm: 'pnpm install --frozen-lockfile',
    yarn: has('.yarnrc.yml') ? 'yarn install --immutable' : 'yarn install --frozen-lockfile',
    bun: 'bun install --frozen-lockfile',
  }[pm];
  const runS = (s) => (pm === 'npm' && s === 'test' ? 'npm test' : `${pm} run ${s}`);
  // a test script in watch mode never ends; turn watching off for this run
  const testS = (s) => {
    const body = scripts[s] ?? '';
    if (/--watchAll(?![\w=-])/.test(body)) return `${runS(s)} -- --watchAll=false`;
    if (/--watch(?![\w=-])/.test(body)) return `${runS(s)} -- --watch=false`;
    return runS(s);
  };
  const first = (...names) => names.find((n) => n in scripts);
  const lines = [`# Node (${pm})${mobileJs ? ', Expo / React Native: simulator, emulator and e2e runs (Detox, Maestro) stay in CI' : ''}`,
    `[ -d node_modules ] || run install ${install}`];
  const tc = first('typecheck', 'type-check', 'check-types', 'tsc');
  if (tc) lines.push(`run typecheck ${runS(tc)}`);
  else if (has('tsconfig.json')) lines.push('run typecheck npx tsc --noEmit');
  else lines.push('todo "typecheck command (none found in package.json)"');
  const lint = first('lint');
  lines.push(lint ? `run lint ${runS(lint)}` : 'todo "lint command (no lint script in package.json)"');
  const noTest = /no test specified/.test(scripts.test ?? '');
  const test = first('test:unit', 'test-unit') ?? (scripts.test && !noTest ? 'test' : undefined);
  lines.push(test ? `run unit-tests ${testS(test)}` : 'todo "unit test command (no test script in package.json)"');
  add(...lines);
}

// iOS: Swift packages and Xcode projects (native code inside an Expo / React Native app is left to CI)
if (has('Package.swift')) add('# Swift package', 'run build swift build', 'run unit-tests swift test');
const xdir = ['', 'ios'].find((d) => ls(d || '.').some((n) => /\.xc(odeproj|workspace)$/.test(n)));
if (xdir !== undefined && !mobileJs) {
  const names = ls(xdir || '.');
  const ws = names.find((n) => n.endsWith('.xcworkspace') && n !== 'project.xcworkspace');
  const proj = ws ? `-workspace ${join(xdir, ws)}` : `-project ${join(xdir, names.find((n) => n.endsWith('.xcodeproj')))}`;
  add('# iOS (Xcode): a compile check here; unit and UI tests on a simulator stay in CI',
    'SCHEME=""   # TODO: your app scheme, see: xcodebuild -list',
    'if [ -z "$SCHEME" ]; then todo "set SCHEME for the iOS build"',
    'elif ! command -v xcodebuild >/dev/null; then echo "skip iOS build: no xcodebuild on this machine"',
    `else run ios-build xcodebuild -quiet ${proj} -scheme "$SCHEME" -destination "generic/platform=iOS Simulator" build CODE_SIGNING_ALLOWED=NO; fi`);
}

// Gradle: Android apps and libraries get unit tests plus Android lint; any other Gradle build (a Spring or
// Kotlin server, a JVM library) gets `check`. Gradle inside an Expo / React Native app is left to CI.
const gdir = ['', 'android'].find((d) => has(join(d, 'gradlew')) || has(join(d, 'build.gradle')) || has(join(d, 'build.gradle.kts')));
if (gdir !== undefined && !mobileJs) {
  const g = has(join(gdir, 'gradlew')) ? `./${join(gdir, 'gradlew')}` : 'gradle';
  const p = gdir ? ` -p ${gdir}` : '';
  const buildFiles = ['', ...ls(gdir || '.').filter((n) => !n.startsWith('.'))]
    .flatMap((d) => ['build.gradle', 'build.gradle.kts'].map((f) => join(gdir, d, f)));
  const android = buildFiles.some((f) => /com\.android\.(application|library)|android\.(application|library)\b/.test(read(f)));
  if (android) add('# Android (Gradle): instrumented tests on an emulator stay in CI',
    `run unit-tests ${g}${p} --quiet test`, `run lint ${g}${p} --quiet lint`);
  else add('# Gradle (JVM): compile, tests and any configured static checks', `run check ${g}${p} --quiet check`);
}

// Python
if (has('pyproject.toml') || has('requirements.txt') || has('setup.py')) {
  const cfg = ['pyproject.toml', 'requirements.txt', 'requirements-dev.txt', 'setup.cfg', 'ruff.toml', '.ruff.toml', 'tox.ini'].map(read).join('\n');
  let px, lines;
  if (has('uv.lock')) { px = 'uv run'; lines = ['[ -d .venv ] || run install uv sync']; }
  else if (has('poetry.lock')) { px = 'poetry run'; lines = ['poetry run python -c "" 2>/dev/null || run install poetry install']; }
  else {
    px = '.venv/bin/python -m';
    const reqs = ['requirements.txt', 'requirements-dev.txt'].filter(has).map((r) => `-r ${r}`).join(' ') || '-e .';
    lines = [`[ -d .venv ] || { python3 -m venv .venv && run install .venv/bin/pip install -q ${reqs}; }`];
  }
  lines.unshift('# Python');
  if (/mypy/.test(cfg) || has('mypy.ini')) lines.push(`run typecheck ${px} mypy .`);
  else lines.push('todo "Python typecheck (mypy or pyright), if you use one"');
  lines.push(/ruff/.test(cfg) ? `run lint ${px} ruff check .` : 'todo "Python lint command (ruff not configured)"');
  lines.push(/pytest/.test(cfg) || has('tests') || has('conftest.py') || has('pytest.ini') ? `run unit-tests ${px} pytest -q` : 'todo "Python test command"');
  add(...lines);
}

if (has('go.mod')) {
  const lint = has('.golangci.yml') || has('.golangci.yaml') ? 'run lint golangci-lint run' : 'todo "Go lint (golangci-lint), if you use it"';
  add('# Go', 'run typecheck go vet ./...', lint, 'run unit-tests go test ./...');
}

if (has('Cargo.toml')) add('# Rust', 'run typecheck cargo check --all-targets --quiet', 'run lint cargo clippy --all-targets --quiet -- -D warnings', 'run unit-tests cargo test --quiet');

if (!out.length) add('# No stack detected', 'todo "add the typecheck, lint and unit test commands for this repo"');

process.stdout.write(readFileSync(template, 'utf8').replace('# @STACK@\n', out.join('\n')));
